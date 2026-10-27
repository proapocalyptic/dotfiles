# Replace qt6ct with hyprqt6engine — Implementation Plan

> **For agentic workers:** execute this plan task-by-task. Each task lists the
> files it touches, the inputs it consumes, the result it produces, and its
> verification. Stop and ask Alex before making package-manager changes or
> overwriting an existing checkout, stage directory, color file, or config.

**Goal:** Replace the Qt 6 platform theme supplied by `qt6ct` with a locally
compiled, locally staged `hyprqt6engine`, using Fusion and retaining the
existing color, icon, and font choices where the new engine supports them.

**Architecture:** Compile upstream `hyprqt6engine` v0.1.0 against the system
Qt 6, but stage its platform-theme and style plugins beneath `~/src` rather
than installing them into `/usr`. Add the staged Qt plugin directory and
platform-theme name to Hyprland's existing Lua environment config. Configure
the engine separately in its own Hyprlang-parsed config file, validate Qt 6
and Qt 5 apps, and remove `qt6ct` only after the new setup works.

**Tech Stack:** Debian GNU/Linux (Forky/sid), apt/dpkg, Qt 6, CMake, C++23,
Hyprland Lua config, hyprqt6engine's Hyprlang config.

**Spec:** User request and decisions recorded here; there is no separate spec file.

---

## Outcome and corrections (completed 2026-09-29)

**Status: done and verified.** The migration is live: Qt 6 apps load the staged
`hyprqt6engine` platform theme with Fusion, the darker palette, and the
configured fonts. Alex confirmed visually that both Qt 6 and Qt 5 apps look
correct. `qt6ct` is installed and awaiting Alex's `sudo apt remove qt6ct`.

The original plan made **three false assumptions** and **missed two upstream
bugs**. All of the inline steps below have been corrected, but read this section
before reusing the plan.

### False assumptions in the original plan

1. **The build needs `-DQT_FIND_PRIVATE_MODULES=ON`.** Upstream's documented
   CMake invocation fails on Debian: `Qt6GuiConfig.cmake` only searches for
   private modules when that variable is set, so without it `Qt6::GuiPrivate`
   is never defined and configuration fails with *"Target links to
   `Qt6::GuiPrivate` but the target was not found"*.
2. **Three files are installed, not two.** `libhyprqt6engine-common.so` installs
   to `<prefix>/lib`, i.e. *outside* the Qt plugin tree, and both plugins link
   against it. The default install strips RPATH, so the plugins load with
   `libhyprqt6engine-common.so => not found`. It needs
   `-DCMAKE_INSTALL_RPATH='$ORIGIN/../../..'`.
3. **Hyprlang config values must not be quoted.** Hyprlang 0.6.8 keeps the `"`
   characters as part of the value, so `font = "A B"` yields the literal string
   `"A B"`. Qt silently strips quotes when parsing font families, which *hides*
   the mistake for fonts, but a quoted `color_scheme` path is simply an invalid
   filename — and the palette then fails to load with no error at all.

### Upstream bugs requiring local patches

Both are present in `v0.1.0` and still unfixed on `main`. Both patches are
saved in `~/src/hyprqt6engine-state/` and documented in that directory's
`BUILD-NOTES.md`.

1. **Style plugin metadata key.** `style/engine.json` declares the key
   `hyprqt6engine`, but `style/plugin.cpp` only honours `hypr-style` and
   `PlatformTheme.cpp` requests `StyleNames = {"hypr-style"}`. `QStyleFactory`
   matches on the JSON metadata key, so the proxy style is never instantiated;
   Qt falls back to an arbitrary installed style (Breeze on this host) instead
   of Fusion, and the `misc:` settings have no effect because they are
   implemented only in `CHyprProxyStyle::styleHint()`. Symptom: silently getting
   the wrong style with no error.
2. **Use-after-free on `g_pConfigManager`.** It is an `inline` global, so the
   platform theme and style plugins share one `CConfigManager`, and both
   constructors assigned to it unconditionally — the second assignment destroyed
   the instance whose handles the first had already cached, leaving the platform
   theme dereferencing freed memory. Only triggers when *both* plugins load, and
   only in apps that query the font or palette after the style is constructed,
   so it presents as an intermittent, app-specific startup segfault. Found via
   `pcmanfm-qt`, which segfaulted 5/5; `QT_STYLE_OVERRIDE=Fusion` masked it
   entirely. After the patch, 5/5 runs survive with identical theming.

### Bugs found in this plan's own approach

- **The `QT_PLUGIN_PATH` snippet was not idempotent.** Hyprland re-executes the
  Lua config on every reload and exports the previous value *before* re-running
   it, so naively prepending the inherited string added another copy of the
   staged path per reload. It reached three copies. The corrected version filters
  the staged root out of the inherited value.
- **`hyprctl dispatch` arguments are evaluated as Lua** on Hyprland 0.56, not as
  a plain command string. `hyprctl dispatch exec foo` is a syntax error; use
  `hyprctl dispatch 'hl.dsp.exec_cmd("...")'`. This is also the practical way to
  inspect the environment a *newly spawned* process receives.

### Expected losses

The engine exposes only ten settings (`theme:` color_scheme, icon_theme, style,
font_fixed, font_fixed_size, font, font_size; `misc:` single_click_activate,
menus_have_icons, shortcuts_for_context_menus). These old qt6ct settings have no
engine equivalent and revert to Qt defaults: `force_raster_widgets`,
`toolbutton_style`, `buttonbox_layout`, `double_click_interval`,
`cursor_flash_time`, `keyboard_scheme`, `wheel_scroll_lines`.
`dialog_buttons_have_icons` and `underline_shortcut` also drop out, but both
style hints were measured to default to enabled, so nothing changes there.

Qt 5 apps fall back to default Qt 5 styling instead of qt5ct, because
`QT_QPA_PLATFORMTHEME` is a single variable and `hyprqt6engine` is a Qt 6-only
plugin. Alex confirmed this looks acceptable.

---

## Global Constraints

- This host is Debian GNU/Linux (`/etc/os-release`: `forky/sid`, codename `forky`), `x86_64`; use Debian package names and apt/dpkg guidance.
- Hyprland configuration is Lua. Edit `~/.config/hypr/hyprland/env.lua` using its existing `hl.env(...)` convention; do not add legacy Hyprland `env = ...` directives.
- `hyprqt6engine.conf` is a separate engine config parsed with Hyprlang, despite being located under `~/.config/hypr`.
- Keep all source, build, and staged-install files under `~/src`; do not install plugin files into `/usr` or `/usr/local`.
- Desired widget style is **Fusion**. Do not carry forward `QT6CT_STYLE=Adwaita-Dark`.
- Qt 5 apps need only remain usable and look acceptable; preserving their exact qt5ct appearance is not required.
- Do not run commands requiring `sudo`. If a privileged package install or removal is needed, present the exact command to Alex and wait for him to run it.
- Do not commit changes unless Alex explicitly asks.

## Verified Host State and Migration Notes

- `qt6-base-dev` 6.10.2, `libhyprutils-dev` 0.14.2, `libhyprlang-dev` 0.6.8, CMake, `pkg-config`, and build tools were present at planning time. Qt 6.10.2 meets the upstream minimum Qt 6.9 requirement.
- `qtpaths6 --plugin-dir` reports `/usr/lib/x86_64-linux-gnu/qt6/plugins`.
- A status query after Alex reported installing the private development package returned `unknown ok not-installed` for `qt6-base-private-dev`. Verify the package state again before building. A bare `dpkg-query -W qt6-base-private-dev` result containing only the package name and no version does not establish that it is installed.
- The apt candidate for `qt6-base-private-dev` was Qt 6.11.2, newer than the installed Qt 6.10.2. If the package is still missing, inspect the proposed apt transaction and ask Alex before accepting unexpected Qt upgrades or other dependency changes.
- `hyprqt6engine` has no candidate in the configured Debian repositories. Upstream has a `v0.1.0` release and documents a CMake build. Its CMake files install `libhyprqt6engine.so` under `platformthemes/` and `libhypr-style.so` under `styles/` beneath Qt's plugin directory.
- Current settings are in `${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf`. They select `/usr/share/qt6ct/colors/darker.conf`, GNOME icons, Fusion, `BlexMono Nerd Font Mono` at 12 pt, and `IBM Plex Sans Medm` at 12 pt. Keep the font family strings as written; do not silently rename them.
- `/usr/share/qt6ct/colors/darker.conf` is owned by the `qt6ct` package. Copy it to a user-owned config path before removing that package.
- `~/.config/hypr/hyprland.lua` imports `hyprland.env`; `~/.config/hypr/hyprland/env.lua` currently sets `QT_QPA_PLATFORMTHEME=qt5ct`, `QT6CT_STYLE=Adwaita-Dark`, and `QT_QPA_PLATFORM=wayland;xcb`. No `QT_PLUGIN_PATH` setting was found in the searched config files.
- The upstream engine settings cover the color scheme, icon theme, style, fonts, single-click activation, menu icons, and context-menu shortcut visibility — and that is the *complete* set (ten keys total, registered in `common/config/ConfigManager.cpp`). The original plan claimed the engine also "supplies defaults matching the current qt6ct values for cursor flash time, double-click interval, toolbutton style, dialog button-box layout, keyboard scheme, UI effects, and wheel scrolling". **That was wrong**: none of those are engine settings, and they revert to stock Qt defaults rather than matching the old qt6ct values. See the outcome section for the full list of expected losses.

---

### Task 1: Confirm prerequisites and preserve rollback state

**Files:**
- Read: `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland/env.lua`
- Read: `${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf`
- Read: `/usr/share/qt6ct/colors/darker.conf`
- Potential backup: `~/src/hyprqt6engine-state/`

**Interfaces:**
- **Consumes:** Host state and target choices listed above.
- **Produces:** Confirmed package status, an unused checkout/stage location, and a rollback copy of the existing Lua environment file. Later tasks must not assume `qt6-base-private-dev` is available until this task confirms it.

- [ ] **Step 1: Recheck the private Qt development package and versions**

Run:

```sh
dpkg-query -W -f='${Status} ${Version}\n' qt6-base-private-dev qt6-base-dev
```

Expected: both packages report `install ok installed` plus a version. If
`qt6-base-private-dev` is not installed, do not proceed to CMake configuration.
Show Alex the proposed apt transaction (for example, `apt-get -s install
qt6-base-private-dev`) and ask before any package changes. Do not run `sudo`.

- [ ] **Step 2: Confirm no target checkout or stage directory will be overwritten**

Check whether `~/src/hyprqt6engine`, `~/src/hyprqt6engine-stage`, or
`~/src/hyprqt6engine-state` already exists. If any exists, inspect its contents
and stop for Alex's direction rather than replacing it.

- [ ] **Step 3: Save the existing Hyprland environment file for rollback**

Create `~/src/hyprqt6engine-state/` and copy
`${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland/env.lua` to
`~/src/hyprqt6engine-state/env.lua.before`. Keep the original Qt6ct config and
package installed throughout testing.

**Verification:** Package query reports the private development package as
installed; target paths are unused or explicitly approved; the backup exists
and matches the current `env.lua`.

---

### Task 2: Build and stage hyprqt6engine under `~/src`

**Files:**
- Create checkout: `~/src/hyprqt6engine/`
- Create build tree: `~/src/hyprqt6engine/build/`
- Create staged plugin tree: `~/src/hyprqt6engine-stage/`

**Interfaces:**
- **Consumes:** Task 1's confirmed Qt development environment and unused paths.
- **Produces:** A staged Qt plugin root at
  `~/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/qt6/plugins`, containing
  the platform-theme and style plugins. Task 4 will expose this exact root to
  Qt via `QT_PLUGIN_PATH`.

- [ ] **Step 1: Clone the upstream release tag**

Run:

```sh
git clone --branch v0.1.0 --depth 1 \
  https://github.com/hyprwm/hyprqt6engine.git \
  "$HOME/src/hyprqt6engine"
```

Expected: checkout is at tag `v0.1.0`. If the target unexpectedly exists,
stop rather than overwriting it.

- [ ] **Step 2: Configure a Release build for Debian's Qt plugin directory**

Run:

```sh
cmake -S "$HOME/src/hyprqt6engine" \
  -B "$HOME/src/hyprqt6engine/build" \
  -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_INSTALL_PREFIX=/usr \
  -DQT_FIND_PRIVATE_MODULES=ON \
  -DCMAKE_INSTALL_RPATH='$ORIGIN/../../..'
```

Both extra flags are **required** on Debian and are not in upstream's README.
Without `QT_FIND_PRIVATE_MODULES=ON`, configuration fails outright because
`Qt6GuiConfig.cmake` gates private-module discovery on that variable. Without the
RPATH, configuration and build both succeed but the installed plugins cannot
resolve `libhyprqt6engine-common.so` — see step 3.

Expected: CMake finds Qt 6.9 or later, Qt build internals/private GUI
components, `hyprutils`, and `hyprlang`; it reports the plugin path as
`/usr/lib/x86_64-linux-gnu/qt6/plugins`. Optional KDE Frameworks packages are
not required for the existing `.conf` color scheme.

- [ ] **Step 3: Build and install into the staging root**

Run:

```sh
cmake --build "$HOME/src/hyprqt6engine/build" --parallel
DESTDIR="$HOME/src/hyprqt6engine-stage" \
  cmake --install "$HOME/src/hyprqt6engine/build"
```

Expected staged files — **three, not two**:

```text
~/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/libhyprqt6engine-common.so
~/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/qt6/plugins/platformthemes/libhyprqt6engine.so
~/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/qt6/plugins/styles/libhypr-style.so
```

The first one is a shared library rather than a plugin, and sits outside the
plugin tree. Task 4 puts only the `qt6/plugins` directory on `QT_PLUGIN_PATH`;
this library is found via the `$ORIGIN/../../..` RUNPATH baked into both plugins
(three directories up from the plugin location).

**Verification:** All three files exist. `objdump -x` on each plugin shows
`RUNPATH $ORIGIN/../../..`, and `ldd` on each reports no missing shared
libraries. No files were installed into `/usr` or `/usr/local`.

---

### Task 3: Copy the palette and configure the engine

**Files:**
- Create if absent: `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/colors/darker.conf`
- Create: `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprqt6engine.conf`

**Interfaces:**
- **Consumes:** The existing qt6ct color scheme and the user's confirmed Fusion preference.
- **Produces:** An engine config that preserves supported appearance settings and references a user-owned color scheme. Task 4 selects this engine through the Qt platform-theme environment.

- [ ] **Step 1: Copy the package-owned palette without overwriting user data**

Copy `/usr/share/qt6ct/colors/darker.conf` to
`${XDG_CONFIG_HOME:-$HOME/.config}/hypr/colors/darker.conf`. If the target
already exists, compare it with the source and ask Alex before replacing it.
Use the resolved absolute path of the copied file in the engine config; do not
assume the config parser expands shell variables in path values.

- [ ] **Step 2: Write `hyprqt6engine.conf` using the engine's Hyprlang syntax**

**Do not wrap any value in double quotes.** Hyprlang does not strip them; the
quote characters become part of the value. Unquoted values may contain spaces.
This fails silently and asymmetrically: `QFont` strips surrounding quotes from a
family name, so quoted *fonts* look correct, while a quoted `color_scheme` is
just an invalid filename and the palette fails to load with no error anywhere.

Set these values:

```ini
# Keep the qt6ct palette available after removing its package.
# Unquoted on purpose: Hyprlang keeps " characters as part of the value.
theme {
    color_scheme = /home/alex/.config/hypr/colors/darker.conf
    icon_theme = gnome
    style = Fusion
    font_fixed = BlexMono Nerd Font Mono
    font_fixed_size = 12
    font = IBM Plex Sans Medm
    font_size = 12
}

misc {
    single_click_activate = true
    menus_have_icons = true
    shortcuts_for_context_menus = true
}
```

Use the resolved absolute path: Hyprlang does not expand `$HOME` or `~`. If
`XDG_CONFIG_HOME` is set to a non-default directory during execution, use the
equivalent resolved absolute path there instead.

The config must be at `$XDG_CONFIG_HOME/hypr/hyprqt6engine.conf` (i.e.
`~/.config/hypr/hyprqt6engine.conf`). This was verified empirically:
`~/.config/hyprqt6engine.conf` is **not** found.

- [ ] **Step 3: Compare supported settings with the old qt6ct config**

Confirm the copied color scheme, GNOME icon theme, Fusion style, exact font
families and sizes, single-click activation, menu icons, and context-menu
shortcuts match the old settings. Leave unsupported `force_raster_widgets`
out; record it as a known non-migrated option. The engine's `misc` settings
also control button/menu-related style hints, so verify the visual result.

**Verification:** The new config has the documented `theme` and `misc`
sections, the color-scheme path exists, and the style value is Fusion.

---

### Task 4: Point the Hyprland Lua session at the staged plugins

**Files:**
- Modify: `${XDG_CONFIG_HOME:-$HOME/.config}/hypr/hyprland/env.lua`

**Interfaces:**
- **Consumes:** Task 2's staged plugin root and Task 3's engine config.
- **Produces:** New Qt processes launched by Hyprland search the staged plugin directory and select `hyprqt6engine` as their platform theme.

- [ ] **Step 1: Add the staged plugin root to `QT_PLUGIN_PATH`**

Use the existing Lua API (`hl.env`) and preserve any inherited plugin path by
prepending the staged path. The filter is **required**: Hyprland re-executes
this file on every config reload and exports the previously-set value *before*
re-running it, so a naive prepend adds another copy of the staged path on every
reload. This made the original snippet grow to three copies.

```lua
-- Make the locally staged Qt 6 plugins discoverable without a system install.
-- The filter below keeps this assignment idempotent across config reloads:
-- Hyprland re-executes this file and exports the previous value before
-- re-running us, so the staged root is normally already present in the
-- inherited string and must not be prepended again.
local stagedQtPlugins = (os.getenv("HOME") or "") ..
    "/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/qt6/plugins"
local inheritedQtPluginPath = os.getenv("QT_PLUGIN_PATH")
if inheritedQtPluginPath and inheritedQtPluginPath ~= "" then
    local extraEntries = {}
    for entry in string.gmatch(inheritedQtPluginPath, "[^:]+") do
        if entry ~= stagedQtPlugins then
            table.insert(extraEntries, entry)
        end
    end
    if #extraEntries > 0 then
        stagedQtPlugins = stagedQtPlugins .. ":" .. table.concat(extraEntries, ":")
    end
end
hl.env("QT_PLUGIN_PATH", stagedQtPlugins)
```

- [ ] **Step 2: Switch the platform theme and remove the obsolete style override**

Change the existing line to:

```lua
hl.env("QT_QPA_PLATFORMTHEME", "hyprqt6engine")
```

Remove `hl.env("QT6CT_STYLE", "Adwaita-Dark")`; Fusion is now selected in
`hyprqt6engine.conf`. Keep `QT_QPA_PLATFORM=wayland;xcb`, scaling, and other
unrelated environment entries unchanged.

- [ ] **Step 3: Review the Lua diff and reload the session config**

Confirm the change uses Lua and `hl.env`, preserves an inherited
`QT_PLUGIN_PATH`, and does not alter unrelated entries.

Note that Hyprland **autoreloads** by default here (`misc:disable_autoreload` is
false), so saving `env.lua` is enough to apply the change to newly spawned
processes. Two consequences that are easy to get wrong:

- **Env vars set at startup are never unset by a reload.** Removing
  `QT6CT_STYLE` from the config does *not* remove it from the environment;
  Hyprland keeps exporting the stale value until it restarts. Log out and back
  in to clear it. (Harmless here, since only the retired qt6ct theme reads it.)
- **Only newly spawned processes see the change.** Apps launched from a terminal
  that predates the edit still carry the old environment. A launcher that
  Hyprland spawns on demand (e.g. `hyprlauncher` bound to SUPER+R) is fine;
  a long-running one is not.

To inspect what a *newly spawned* process actually receives, dispatch a probe
through the compositor. Note that on Hyprland 0.56 `hyprctl dispatch` evaluates
its argument as **Lua**, so plain `hyprctl dispatch exec ...` is a syntax error:

```sh
hyprctl dispatch 'hl.dsp.exec_cmd("/tmp/env-probe.sh")'
```

**Verification:** A freshly spawned process reports the intended
`QT_QPA_PLATFORMTHEME` and a staged `QT_PLUGIN_PATH` containing the staged root
exactly once; `QT_QPA_PLATFORM` retains its prior value.

---

### Task 5: Validate Qt apps, then retire qt6ct

**Files:**
- No additional files unless validation identifies a required adjustment.
- Potential package removal: Debian package `qt6ct` (only after user approval of the presented privileged command).

**Interfaces:**
- **Consumes:** The staged plugins, engine config, and updated Lua environment from Tasks 2–4.
- **Produces:** A verified replacement with a tested rollback path and, after approval, no runtime dependency on the qt6ct package for Qt 6.

- [ ] **Step 1: Confirm Qt loads the staged theme plugin**

Launch a Qt 6 Widgets application from a fresh Hyprland process with
`QT_DEBUG_PLUGINS=1` enabled. Confirm Qt finds
`platformthemes/libhyprqt6engine.so` under the staged plugin root and reports
no plugin-load or missing-library errors. Use the installed `qt6ct` utility as
a convenient Qt 6 Widgets smoke-test app before removing its package.

- [ ] **Step 2: Inspect appearance and settings**

Check that the app uses Fusion, the darker palette, GNOME icons, and the
configured fonts at 12 pt. Exercise menus, single-click activation, dialogs,
and shortcuts. Test at least one other Qt 6 app used regularly, if available.

- [ ] **Step 3: Smoke-test Qt 5 apps**

Open at least one regularly used Qt 5 app. Confirm it launches and looks
acceptable. Because the platform theme and plugin path are session-wide, Qt 5
may fall back from qt5ct or emit an ignored-plugin warning; acceptable visual
fallback is fine. If a Qt 5 app fails to launch or looks unacceptable, stop
and isolate the staged Qt 6 plugin path/theme for Qt 6 launchers before
removing qt6ct.

- [ ] **Step 4: Remove qt6ct only after successful tests**

Keep the copied color scheme and old config. Present this command to Alex and
wait for him to run it; do not use `sudo`:

```sh
sudo apt remove qt6ct
```

Keep `qt5ct` installed unless Alex separately asks to remove it. Do not
delete the staged build or rollback backup as part of package removal.

**Verification:** Fresh Qt 6 apps use the staged hyprqt6engine plugin and
Fusion theme; Qt 5 smoke-test apps remain usable and acceptable; the copied
palette remains available after qt6ct removal.

**Rollback:** Restore `env.lua` from
`~/src/hyprqt6engine-state/env.lua.before`, restart the session, and relaunch
Qt apps. Keep `${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf` and the
`qt6ct` package until testing passes so rollback remains available. If qt6ct
was removed, present `sudo apt install qt6ct` for Alex to run.

## Updating hyprqt6engine later

The staged plugins are a build of a **local checkout**, not an installed package,
so an update is a re-clone/re-pull plus a rebuild and re-stage. `~/src` and
`~/.config` need no changes, because `env.lua` points at the fixed stage path
rather than at a version.

**First, check whether the patches are still needed.** Both bugs are unfixed
upstream as of `main`, so assume they are still needed — but do not re-apply
blindly, because a future release may have fixed them and the patch would then
either conflict or be a no-op that double-defines `ensureConfigManager()`.

```sh
# does style/engine.json still have the wrong key?
grep -A1 '"Keys"' ~/src/hyprqt6engine/style/engine.json
# is the manager still assigned unconditionally in both constructors?
grep -rn 'g_pConfigManager = makeUnique' ~/src/hyprqt6engine
```

If the grep still shows the bug, re-apply both patches; if not, skip whichever is
fixed. Then rebuild and re-stage using the commands in
`~/src/hyprqt6engine-state/BUILD-NOTES.md`, and re-run the checks in Task 5
before trusting the result.

Two failure modes to watch for on update:

- **A new upstream release may install more than three files, or move them.** The
  `QT_PLUGIN_PATH` entry only names the `qt6/plugins` directory, so new plugins
  under it are picked up automatically, but a new *library* outside the plugin
  tree needs a new/updated RPATH. Check `ldd` on every staged `.so`.
- **A new config key may be added.** Compare the engine's registry
  (`common/config/ConfigManager.cpp`) against `hyprqt6engine.conf`; unknown keys
  are ignored silently, so a newly added setting will not warn you.

## References

- Upstream release: <https://github.com/hyprwm/hyprqt6engine/tree/v0.1.0>
- Upstream build instructions: <https://github.com/hyprwm/hyprqt6engine>
- Hyprland configuration and supported engine options: <https://wiki.hypr.land/Hypr-Ecosystem/hyprqt6engine/>
- Local Hyprland Lua API stub: `/usr/share/hypr/stubs/hl.meta.lua` (`hl.env` declaration).
- **Local build record (authoritative for the current install):** `~/src/hyprqt6engine-state/BUILD-NOTES.md`
- **Local patches:** `~/src/hyprqt6engine-state/hyprqt6engine-v0.1.0-style-plugin-key.patch`, `~/src/hyprqt6engine-state/hyprqt6engine-v0.1.0-config-manager-uaf.patch`
