# Navi reference (cheat authoring)

**Purpose:** authoritative reference for *writing and editing navi `.cheat` files*
on this machine. Not a navi user guide — for using navi, read the official docs
in `navi-official-docs/`.

**Sources:** official docs extracted from `denisidoro navi master docs.zip`
(→ `navi-official-docs/`, upstream `master`, retrieved 2026-10-03), cross-checked
against the **installed binary, navi 2.24.0**, and against the conventions in
existing cheats in `~/.local/share/navi/cheats/`.

**Verified:** 2026-10-03. Claims are labelled:

| Label | Meaning |
|---|---|
| **[V]** | verified empirically on this machine (navi 2.24.0) |
| **[D]** | from official `master` docs, *not* verified against 2.24.0 |
| **[H]** | house convention observed in local cheats, not a navi rule |

> **The single most important caveat in this document:** the extracted docs are
> from `master` (≈2.25/2.26-era), the installed binary is **2.24.0**. Where they
> disagree, `master` wins as the *intent* but 2.24.0 wins as the *reality*.
> Every known divergence is collected in [Version drift](#9-version-drift-master-docs-vs-installed-2240).

---

## 1. File format

A cheatsheet is any file ending `.cheat` or `.cheat.md` holding one or more
**cheat sections**. A section starts at a `%` tag line and runs until the next
`%` line or EOF. **[D]**

| Element | Syntax | Meaning |
|---|---|---|
| Tags / cheat title | `%` | Starts a new cheat. Comma-separated tags double as the search keys. |
| Description | `#` | Human-readable description, shown as navi's middle column. |
| Metacomment | `;` | Ignored by navi. Use for editor notes to self and future readers. |
| Pre-defined variable | `$` | A command producing the list of candidate values. |
| Extended cheats | `@` | Tags of another cheat whose variables to inherit. |
| Executable command | anything else | Non-empty, non-`%#$;@` lines form the snippet to run. |

Canonical minimal example — `navi info cheats-example` **[V]**:

```sh
% first cheat

# print something
echo "My name is <name>!"

$ name: whoami
```

Minimal example with all six elements:

```sh
% git, code
; Editor note: tags are the search surface, so keep them tool-first.
# Change branch
git checkout <branch>

$ branch: git branch | awk '{print $NF}'
```

### Ordering within a section

navi does **not** require `$` definitions after the snippet. Official examples
put the snippet first and variables last; `~/.local/share/navi/cheats/figlet.cheat`
does the same. Follow that: **tags → `#` description → `;` notes → snippet →
`$` variables**, with a blank line before the snippet and before the variables.

---

## 2. Variables

Variables are written as `<name>` inside the snippet. Names are **alphanumeric
and `_` only** — no hyphens, no dots. **[D]**

### 2.1 Free input (no choices)

If a variable has **no** `$` line, navi prompts with an empty fzf field and the
user types anything. To make that intent explicit (and to allow flags/validation),
declare it with `---` and no command:

```sh
$ text: ---
```

### 2.2 Choices from a command

Anything after `$ name: ` is a shell command; its **stdout, one candidate per
line**, becomes the choice list. Use `echo -e` for multi-line lists. **[D]**

```sh
$ branch: git branch | awk '{print $NF}'
$ color: echo -e "red\ngreen\nblue"
```

### 2.3 The `---` flag separator

`---` ends the command and starts navi-specific flags controlling how fzf
presents the choices and how the selection is used.

```sh
$ var: <command producing lines> --- <flags...>
$ var: --- <flags...>                 # free input + flags
```

#### Flags recognised by navi **[D]**

| Flag | Purpose |
|---|---|
| `--column <n>` | Extract column *n* from the selected line. |
| `--map <bash_code>` | **[experimental]** Pipe the value through a shell command. |
| `--prevent-extra` | **[experimental]** Restrict input to the offered suggestions. |
| `--fzf-overrides <arg>` | **[experimental]** Pass an arbitrary arg to fzf for this variable. |
| `--expand` | **[experimental]** Split each selected line into separate arguments. |

#### Flags forwarded verbatim to fzf **[D]**

`--multi`, `--header-lines <n>`, `--delimiter <regex>`, `--query <text>`,
`--filter <text>`, `--header <text>`, `--preview <bash_code>`,
`--preview-window <text>`

#### Verified working on 2.24.0 **[V]**

`--column`, `--header-lines`, `--delimiter`, `--map`, `--prevent-extra`,
`--header`, `--preview`, `--fzf-overrides` all parse and behave as documented:

```sh
$ image_id: printf 'REPO\tTAG\tID\nfoo/bar\tlatest\tabc123\n' --- --column 3 --header-lines 1 --delimiter '\t'
# → selecting row 2 yields  abc123      (docker rmi abc123)
```

### 2.4 `--map` is bypassed for preset variables **[V]**

⚠ **When a variable is supplied from the environment (navi's scripting mode),**
navi skips the fzf pipeline entirely — **including `--map`**. Observed on 2.24.0:

```sh
$ mapped: --- --map "tr 'a-z' 'A-Z'"
```

| Invocation | Result | `--map` ran? |
|---|---|---|
| `mapped=hello navi --print …` | `echo hello` | no (harmless here) |
| `mapped=abc navi --print …` | `echo abc` | **no** — expected `ABC` |
| `num=7 navi --print …` (validating map rejecting `7`) | `echo 7`, exit 0 | **no** — expected rejection |
| `num=abc navi --print …` | `echo abc`, exit 0 | **no** — expected rejection |

**Consequence for authoring:** a `--map` validator is *advisory for the
interactive path only*. Never rely on it to sanitise untrusted input that
arrives via `<var>=…` in a script. Validation is for the human at the prompt.

### 2.5 The four-backslash rule **[V]**

To make a choice whose *value* is a literal backslash escape — e.g. `'\r'`, which
`tr` then interprets as carriage return — the `.cheat` file needs **four**
backslashes. Two are consumed by the shell's double-quote parsing, two by
`echo -e`.

Verified with `od -c`:

| In the `.cheat` file | `echo -e` emits | Result |
|---|---|---|
| `'\\\\r'` (4 backslashes) | `' \ r '` | ✅ literal `'\r'`, `tr` strips CRs |
| `'\\r'` (2 backslashes) | `'` **CR** `' ` | ❌ real carriage-return byte, broken choice |

```sh
; ✅ correct — choice is the literal string  '\r'
$ delete: echo -e "'\\\\r'\n' '\n'\\\\n'"

; ❌ wrong — choice contains a real CR/LF byte
$ delete: echo -e "'\\r'\n' '"
```

**Verification procedure — run the exact `$ var:` command and inspect the bytes:**

```sh
echo -e "'\\\\r'\n' '" | od -c     # expect  '  \  r  '  \n  '  '  \n
```

Only one choice per file needs this treatment, but the rule applies to every
`echo -e` choice containing a backslash escape. This is why
`~/.local/share/navi/cheats/tr.cheat` is full of `\\\\r` / `\\\\n` **[H]**.

### 2.6 Variables as multiple arguments **[D]**

`--multi` lets the user select several lines; `--expand` then emits each as its
own argument rather than one newline-joined blob.

```sh
cat <jsons>
$ jsons: find . -iname '*.json' -type f -print --- --multi --expand
# → cat "file1.json" "file2.json"
```

### 2.7 Variable dependency

**Implicit** — use `<other_var>` inside a `$` command, exactly as in a snippet:

```sh
# prints /my/pictures/wallpapers  [V]
$ pictures_folder: echo "/my/pictures"
$ wallpaper_folder: echo "<pictures_folder>/wallpapers"
```

**Explicit** — prefix with `$`. Needed when the referencing command is itself
quoted, since `$var` expands *before* navi substitutes anything:

```sh
$ x: echo "hello hi" | tr ' ' '\n'
$ y: echo "$x foo;$x bar" | tr ';' '\n'   # → "hello foo", "hello bar"
```

If a dependency is only needed to *build* another value and should not appear in
the snippet, consume it with `:` — `: <x>; echo <y>`. **[D]**

### 2.8 navi never inserts whitespace between substitutions **[V]**

Substitution is literal. `<a><b>` yields `xy`, not `x y`. Always place the space
in the template:

```sh
aunpack <f> <trash>          # ✅ "aunpack x.zip && gio trash …"
aunpack <f><trash>           # ❌ "aunpack x.zip&& gio trash …"
```

---

## 3. Cheat-level features

### 3.1 Extended cheats (`@`) **[D]**

`@` inherits another cheat's context (its variables) by tag.

```sh
% dirs, common
$ pictures_folder: echo "/my/pictures"

% wallpapers
@ dirs, common

# prints /my/pictures/wallpapers
echo "<pictures_folder>/wallpapers"
```

Tag the shared section with a distinctive token (`common`) so it is findable but
unlikely to be picked as a cheat in its own right.

### 3.2 Multiline snippets **[V]**

Backslash continuation:

```sh
echo foo
true \
   && echo yes \
   || echo no
```

Or a fenced code block (survives line-wrapping in editors; preferred for long
snippets) **[V]**:

````sh
```sh
echo foo
true \
   && echo yes \
   || echo no
```
````

### 3.3 Aliases (convention, not a feature) **[D]**

navi has no alias primitive. The community convention is a marker in the
description plus a wrapper using `--query … --best-match`:

```sh
% aliases

# This is one command :: el
echo lorem ipsum
```

```bash
navialias() { navi --query ":: $1" --best-match; }
alias el="navialias el"
```

Aliases only work when navi is used as a shell widget.

---

## 4. Authoring conventions used in this repo **[H]**

These are local house style, observed in `tr.cheat`, `figlet.cheat`,
`find.cheat`. They are conventions, not navi requirements.

1. **Tag lines are search keywords, tool first.** `% shell, text, case, tr` —
   generic activity words *plus* the tool name. This is what makes navi's fuzzy
   search land on the right cheat.
2. **One cheat per distinct *mode of operation*, not one per tool.**
   `tr.cheat` has six sections (translate / delete / squeeze / complement /
   filter / split) rather than one section with a mode variable. Prefer many
   small explicit sections when modes are genuinely different.
3. **Optional flags go in a blank-first variable.** `figlet.cheat`:
   `$ mode: echo -e "\n-s\n-S\n-k"` — the empty first choice means *mash Enter for
   the plain command*. See [§5.1](#51-optional-command-segment-via-an-empty-choice).
4. **Free-input variables for file paths**, not enumerated ones:
   `$ file: ---` then `cmd < <file>`.
5. **Document file handling in the snippet.** `tr.cheat` opens with `;` notes
   explaining that cheats read via `< file`, print to stdout, how to save, and the
   in-place idiom `cmd < file > file.tmp && mv file.tmp file` for tools lacking `-i`.
6. **Choice lists carry no annotations.** Navi substitutes the *whole line*, so
   `'-F gay'  # fun` would inject `# fun` into the command. Put explanations in
   `;` metacomments or `#` description lines instead — this is exactly what
   `tr.cheat` does (a `;` line enumerating every choice).
7. **Validate `.cheat` output after writing.** See [§7](#7-verification-workflow).

---

## 5. Recipes

### 5.1 Optional command segment via an empty choice

Toggle any suffix (pipe, redirect, `&&` chain) by making the *first* choice of a
variable empty. **[V]**

```sh
% archives, extract
# Extract each archive, optionally trashing it afterwards
$ delete: echo -e "\n&& gio trash \"\$f\""
$ dir: ---

for f in "$dir"/*.{zip,tar.gz,rar,7z}(N); do aunpack "$f"<delete>; done
```

`echo -e "\n…"` emits an empty first line then the segment. Verified: blank →
`aunpack x.zip`; segment → `aunpack x.zip && gio trash "$f"`. **[V]**

> Remember the space from [§2.8](#28-navi-never-inserts-whitespace-between-substitutions-v) —
> `<f><delete>` is wrong; `<f> <delete>` is right.

### 5.2 Consistent multi-word arguments (bake the quotes into the choice)

When several shell words must stay in sync (`tr` SET1/SET2, key–value pairs),
bake the whole quoted group into **one** choice so the user cannot select a
mismatched pair. **[V]**

```sh
% shell, text, case, tr
# Convert a file's text case to uppercase or lowercase
$ tr_args: echo -e "'[:upper:]' '[:lower:]'\n'[:lower:]' '[:upper:]'"
$ file: ---

tr <tr_args> < <file>
```

Choice 1 is the literal `'[:upper:]' '[:lower:]'`; after substitution the shell
consumes the quotes and `tr` receives two arguments.

### 5.3 Case conversion with sed

```sh
% shell, text, case, sed
# Convert piped text to lowercase or uppercase using sed
$ case: echo -e '\\L\n\\U'
$ text: ---

echo "<text>" | sed 's/.*/<case>&/'
```

Single-quoted `'\\L'` → `echo -e` sees `\\L` → emits `\L`. **Note this is the
two-backslash form and is correct here**, because the desired choice *is* the
two-character token `\L` that `sed` must receive — there is no shell double-quote
layer in between. The four-backslash rule applies when the choice must contain a
literal backslash *inside* further quoting, as in `'\r'` for `tr`. **[V]**

### 5.4 Validating/constraining typed input

```sh
$ alpha: --- --map "tr -d '#'"
$ rgb: --- --map "awk '{if (\$1 ~ /^([0-9a-f]{6}|[0-9a-f]{3})\$/) print \$1; else {print \"Error: expected #rgb or #rrggbb\"; exit 1}}'"
```

`---` with no command = empty input field. `--map` pipes the typed value through
the script. Never write `echo "instruction" ---` — that text becomes the *only
selectable choice* instead of a prompt. **[D]**

Escaping inside a `--map` embedded in a double-quoted YAML-free cheat line:
`\$1` reaches awk as `$1`; `\$` reaches it as the regex anchor. Remember
[§2.4](#24---map-is-bypassed-for-preset-variables-v): this guard does not apply
to env-preset values.

### 5.5 Choosing a direction from live system state

```sh
$ type: echo -e "-type f\n-type l\n-type d"
$ name: ---

find <path> <type> -name '<name>'
```

Keep `type` **not** blank-first when the command is meaningless without it —
`find <path> -name x` silently searches everything. This is the exception to the
blank-first rule: **blank-first only for genuinely optional arguments.** **[H]**

---

## 6. CLI, config, and environment

### 6.1 Commands (verified on 2.24.0) **[V]**

```
navi [OPTIONS] [COMMAND]
Commands: fn · repo · widget · info · help
```

| Command | Subcommands / values (2.24.0) |
|---|---|
| `navi info <INFO>` | `cheats-example`, `cheats-path`, `config-path`, `config-example` |
| `navi repo <CMD>` | `add <url>`, `browse` |
| `navi widget [SHELL]` | `bash`, `zsh`, `fish`, `elvish`, `nushell`, `power-shell` (default `bash`) |
| `navi fn <FUNC> [ARGS…]` | `url::open`, `welcome`, `widget::last_command`, `map::expand`, `temp` |

| Option | Meaning |
|---|---|
| `-p, --path <PATH>` | Colon-separated dirs of `.cheat` files, overrides config |
| `--print` | Print the snippet to stdout instead of executing — **the safe test mode** |
| `--best-match` | Auto-select the snippet matching `--query` |
| `--prevent-interpolation` | Skip variable interpolation entirely |
| `-q, --query <QUERY>` | Prepopulate the search field |
| `--tldr <Q>` / `--cheatsh <Q>` | Search tldr-pages / cheat.sh instead of local cheats |
| `--tag-rules <RULES>` | Tag filter; `!` prefix negates, e.g. `git,!checkout` |
| `--finder <FINDER>` | `fzf` or `skim` |
| `--fzf-overrides <ARG>` | fzf overrides for *snippet* selection |
| `--fzf-overrides-var <ARG>` | fzf overrides for *variable value* selection |

### 6.2 Scripting mode **[D]**

| Form | Effect |
|---|---|
| `navi --query "…" --best-match` | Pick the cheat non-interactively; still prompts for variables |
| `<var>="v" navi --query … --best-match` | Preset a variable; **no prompt for it** |
| `<var>__query="v" navi …` | Preset an fzf query; still prompts, narrowed |
| `<var>__best="v" navi …` | Preset and auto-pick the best match; no prompt |
| `<var>__filter="v" navi …` | fzf `--filter`; selects non-interactively (needs a tty) |

Also `--tldr`/`--cheatsh` take a `<query>` variable in `navi.cheat` itself, e.g.
`navi --tldr "<query>"`. **[D]**

### 6.3 Configuration file **[V]**

`~/.config/navi/config.yaml` (override with `$NAVI_CONFIG`). On this machine:

```yaml
style:
  tag:     { color: cyan,  width_percentage: 18, min_width: 15 }
  comment: { color: blue,  width_percentage: 32, min_width: 40 }
  snippet: { color: white }
finder:
  command: fzf
  overrides: "--preview-window=bottom:40%:wrap --height=80%"
cheats:
  paths:
    - $XDG_DATA_HOME/navi/cheats/
shell:
  command: zsh          # shell used to generate variable choices
client:
  tealdeer: true        # use local tealdeer for --tldr
tldr:
  command: tldr
```

Notes:

- `finder.overrides` applies to **snippet** selection; `finder.overrides_var` to
  **variable value** selection. `FZF_DEFAULT_OPTS` applies to both. **[D]**
- `shell.command` is the shell that runs each `$ var:` command. It is `zsh` here
  — so **`echo -e` semantics are zsh's**, which is why the four-backslash rule
  matters and why `printf` is the safer alternative when writing new choices.
- `shell.finder_command` is the shell used inside fzf (defaults to bash).
- The configured `cheats.paths` entry resolves to
  `/home/alex/.local/share/navi/cheats/`, which **is also navi's built-in
  default** on this machine. Whether navi expands `$XDG_DATA_HOME` in the config
  is therefore untestable here — the two paths coincide. Prefer a literal path
  or `~` to remove the ambiguity.
- Cheatsheet path resolution order: `$NAVI_PATH` → config file → built-in
  default. **[D]** `$NAVI_PATH` is currently **unset**. `$NAVI_PATH` is *ignored*
  by `navi repo add`. **[D]**

### 6.4 Environment variables

| Variable | Effect |
|---|---|
| `NAVI_PATH` | Colon-separated cheatsheet dirs |
| `NAVI_CONFIG` | Config file path |
| `NAVI_CONFIG_YAML` | Config content inline |
| `NAVI_FZF_OVERRIDES` | fzf overrides, snippet selection |
| `NAVI_FZF_OVERRIDES_VAR` | fzf overrides, variable selection |
| `FZF_DEFAULT_OPTS` | fzf overrides, all cases |
| `RUST_LOG` | Log level, e.g. `RUST_LOG=debug navi` |

Log file lands **next to the config file** — here `~/.config/navi/navi.log`
(present, currently empty). If that directory doesn't exist, no log is written. **[D]**

### 6.5 Widgets **[D]**

`eval "$(navi widget bash)"` in `.zshrc` (or `bash`/`fish`/`elvish` variants;
Nushell needs the two-step `save` + `source`). Default key: <kbd>Ctrl+G</kbd>.
Widget behaviour is not configurable — run `navi widget bash`, then edit the
emitted code in your rc file. There is **no xonsh widget in 2.24.0**. **[V]**

---

## 7. Verification workflow

`--print` renders the assembled command without executing it. Combined with
env-preset variables this gives a fully non-interactive render.

```sh
# 1. render one cheat, no execution, no variable prompts
branch=main navi --print --path ~/.local/share/navi/cheats \
  --query "change branch" --best-match

# 2. check a `$ var:` choice list in isolation (the four-backslash check)
echo -e "'\\\\r'\n' '" | od -c

# 3. check a column-extraction variable renders the value you expect
img__filter=abc123 navi --print --path <dir> --query "<comment>" --best-match

# 4. list what navi actually sees (no execution)
navi --print --path <dir> --query "<tag>" --best-match
```

Caveats **[V]**:

- Always pass `--path` explicitly in tests; do not rely on ambient discovery.
- `__filter` and anything else driving fzf **needs a real tty**. In a
  non-interactive shell fzf fails with `inappropriate ioctl for device` and
  yields **empty variable values** while still exiting 0 — a silent false
  negative. Do not conclude a cheat is broken from that output; either test in a
  real terminal or preset the variable directly.
- `--best-match` requires the query to match the `#` description or tags.

---

## 8. Pitfalls

| Pitfall | Consequence | Do instead |
|---|---|---|
| Trailing text on a choice line | Injected into the command | Explanations go in `;` or `#` |
| 2 backslashes where 4 are needed | Real CR/LF byte in the choice | Four-backslash rule; verify with `od -c` |
| `<a><b>` adjacent | `xy`, no space | Put the space in the template |
| `echo "prompt" ---` | Prompt becomes the only choice | `$ x: ---` and describe in `#` |
| Optional arg with non-blank default | Users must answer prompts they don't care about | Blank-first `echo -e "\n…"` |
| Required arg with blank default | Command silently misfires | Keep the real value first |
| Repeated `$ var:` lines | May not render as choices (2.24.0) | One `$` line with `echo -e "a\nb\nc"` |
| Relying on `--map` for validation | Bypassed for preset values | Validate at the call site too |
| Testing fzf paths without a tty | Empty values, exit 0 | Real terminal, or preset the variable |
| Assuming `master` docs match 2.24.0 | Flags/commands may not exist | Check `navi --help` / `navi info --help` |

---

## 9. Version drift: master docs vs installed 2.24.0

| Feature | `master` docs | Installed 2.24.0 **[V]** |
|---|---|---|
| `navi info default-config-path` | current name | ❌ **absent** — use `config-path` |
| `navi info default-cheats-path` | current name | ❌ **absent** — use `cheats-path` |
| `navi info config-path` / `cheats-path` | deprecated | ✅ present and working |
| `finder.delimiter_var` config key | documented | ❌ **not in 2.24.0's `config-example`** |
| `--delimiter` top-level CLI flag | implied by config docs | ❌ **not in `navi --help`** (but works as a *variable* flag) |
| xonsh widget | documented | ❌ **not in `navi widget --help`** |
| `--prevent-interpolation` | not in the extracted docs | ✅ **exists** in 2.24.0 |
| `cheats.paths` (list) | current | ✅ present in 2.24.0's config-example |

Practical rule: **`navi info config-example` and `navi <cmd> --help` are the
authority for what this binary supports** — they are generated from the installed
version, whereas `navi-official-docs/` is `master`.

---

## 10. Source map

Which extracted file answers which question.

| Question | File under `navi-official-docs/` |
|---|---|
| Full cheat syntax, all variable flags | `cheatsheet/syntax/README.md` |
| Where cheats live, `--tldr`/`--cheatsh`, query-vs-selection keys | `cheatsheet/README.md` |
| Cheatsheet repos, auto-update via cron | `cheatsheet/repositories/README.md` |
| Config schema, paths, colours, fzf overrides, shell choice | `configuration/README.md` |
| Annotated config file | `examples/configuration/config-example.yaml` |
| Minimal cheat | `examples/cheatsheet/example.cheat` |
| navi's own cheats (incl. `$ query` usage) | `examples/cheatsheet/navi.cheat` |
| `navi info` reference | `usage/commands/info/README.md` |
| `navi repo` reference | `usage/commands/repo/README.md` |
| Scripting / preset variables | `usage/shell-scripting/README.md` |
| fzf override precedence | `usage/fzf-overrides/README.md` |
| Widget install per shell | `widgets/README.md` |
| Tmux / Vim integrations | `widgets/howto/TMUX.md`, `widgets/howto/VIM.md` |
| `--path`, logging | `usage/README.md` |
| Install methods (n/a here — already installed) | `installation/README.md` |
| Alfred integration — **removed in 2.16.0, do not use** | `deprecated/Alfred/README.md` |

Related local material: `~/.local/share/navi/cheats/` (working cheats, best
source of house style), `~/.config/navi/config.yaml` (live config),
`navi fn welcome` (navi's own cheatsheet, interactive).

Editor support: VS Code extension
[`@yanivmo/navi-cheatsheet-language`](https://marketplace.visualstudio.com/items?itemName=yanivmo.navi-cheatsheet-language).
Vim rules are in `widgets/howto/VIM.md`.