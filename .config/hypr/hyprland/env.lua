-- env.lua — environment variables (was env.conf)

-- Editor
hl.env("EDITOR", "/home/alex/.local/bin/nvim-open")
hl.env("VISUAL", "/home/alex/.local/bin/nvim-open")

-- Hyprland Config Directory
-- Fallback safely to standard spec if XDG_CONFIG_HOME isn't initialized yet
local configPath = (os.getenv("XDG_CONFIG_HOME") or (os.getenv("HOME") .. "/.config")) .. "/hypr"

-- Export the variable cleanly for my scripts
-- hl.env("HYPR_DIR", configPath)

-- Path
hl.env("PATH",
    os.getenv("HOME") .. "/.config/hypr/scripts:" ..
    os.getenv("HOME") .. "/.config/waybar:" ..
    "/home/alex/.local/bin:" .. (os.getenv("PATH") or ""))

-- Cursor
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")

-- Qt theming
-- hyprqt6engine is built locally and staged under ~/src rather than installed
-- into /usr, so Qt has to be told where to look for its two plugins:
--   platformthemes/libhyprqt6engine.so  (the platform theme)
--   styles/libhypr-style.so             (a proxy style whose base is Fusion)
-- QT_PLUGIN_PATH is additive: Qt still searches its own built-in plugin dir,
-- so prepending the staged root cannot hide system plugins. Any inherited
-- value is preserved in case something outside Hyprland already set one.
local stagedQtPlugins = (os.getenv("HOME") or "") ..
    "/src/hyprqt6engine-stage/usr/lib/x86_64-linux-gnu/qt6/plugins"
-- Carry over any QT_PLUGIN_PATH set from outside Hyprland, but skip the staged
-- root itself. Hyprland re-executes this file on every reload, and it exports
-- the value set by the previous load *before* re-running us, so naively
-- prepending the inherited string would add another copy of the staged path on
-- every reload. Filtering it out keeps this assignment idempotent.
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

-- Select the staged engine as the platform theme.
-- Note: Qt 5 apps share this variable; they will not find a Qt 5 plugin by
-- this name and fall back to the default platform theme. qt5ct remains
-- installed, and this is an accepted trade-off.
hl.env("QT_QPA_PLATFORMTHEME", "hyprqt6engine")
-- QT6CT_STYLE was removed: the widget style is now chosen by
-- ~/.config/hypr/hyprqt6engine.conf (theme:style = "Fusion").

-- Wayland compatibility
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
hl.env("MOZ_ENABLE_WAYLAND", "1")

-- xwayland scaling
hl.env("GDK_DPI_SCALE", "1.25")
hl.env("QT_ENABLE_HIGHDPI_SCALING", "1")
hl.env("QT_SCALE_FACTOR", "1.25")


-- -- App-specific
-- LibreOffice: use GTK4 backend)
hl.env("SAL_USE_VCLPLUGIN", "gtk4")
hl.env("YDOTOOL_SOCKET", os.getenv("XDG_RUNTIME_DIR") .. "/.ydotool_socket")

-- TaskWarrior
hl.env("TASKRC", "/home/alex/.config/task/.taskrc")
