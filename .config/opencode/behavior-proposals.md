# Behavior-file improvement proposals

This local log holds proposals for durable, machine-wide improvements to files that shape future agent behavior. It is a proposal register, not a work journal: session operations, project-specific fixes, debugging notes and incident records do not belong here, even when the work touched opencode's own tooling. A global-instruction trial may be added to `Agents.local.md` only after Alex explicitly approves the trial; other target files require specific approval before editing.

## Pending review

### Trialing: relocate the "Editing these instructions" section out of AGENTS.md

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/AGENTS.md` → `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/Agents.local.md`
- **Observed issue/evidence:** In the 2026-10-19 session a new `# Editing these instructions` section ("do not over-weight the conversation that prompted an instruction edit") was added directly to `AGENTS.md`. The established workflow (`Agents.local.md` → "Trial and edit boundaries") requires a proposed global-instruction change to be staged in `Agents.local.md` as a trial first, and `editing_AGENTS.md` requires explicit approval before editing `AGENTS.md`. As it stands the section sits in `AGENTS.md`, which bypasses that workflow.
- **Proposed change:** Move `# Editing these instructions` from `AGENTS.md` into `Agents.local.md` as a trial, record that it implements this proposal, and promote it to `AGENTS.md` only on explicit approval.
- **Expected benefit:** Keeps the master `AGENTS.md` stable and honours the trial/approval process.
- **Status:** Trialing — staged in `Agents.local.md` as "Editing these instructions (trial)" on 2026-10-22; earliest promotion review 2026-10-29 under the one-week minimum; promote only on explicit approval

### Treat write-capable credentials as secret-bearing (`/api/config` is not redacted)

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/Agents.local.md` (trial), then `AGENTS.md`
- **Observed issue/evidence:** Originally filed during the V2 migration because `opencode debug config` printed raw MCP Authorization headers. Re-tested 2026-10-23 on `2.1.4`: the CLI now redacts those headers. `opencode api get /api/config` still returns resolved MCP `Authorization` headers in plaintext. After Alex reported an earlier transcript cleanup, a follow-up audit found one new live occurrence of the Context7 credential in assistant-authored diagnostic text (no value printed); the initial prefix-based check overcounted three candidate rows, while an exact-format check confirmed one actual occurrence. This shows that assistant-generated diagnostics can create fresh transcript copies and that prefix-only scans can produce false positives. Earlier transcript counts (6 and 9 rows) describe the pre-cleanup audit, not the current state.
- **Proposed change:** Replace the CLI-specific rule with one scoped to credentials that can write to repositories, infrastructure, or accounts. Never save, paste, quote, or commit `opencode api get /api/config` output while it contains such a credential; use `opencode debug config` for inspection and extract only needed fields. Avoid full dumps of credential-bearing files, redact values before tool output, and never repeat values from context in assistant text, tool arguments, logs, or memories. For presence/removal checks, match exact formats or local fingerprints and return only counts or nonsecret metadata. Read-only reference credentials remain subject to ordinary hygiene and do not need the same incident response, while the basic no-repetition precautions still apply.
- **Expected benefit:** Keeps write-capable tokens out of shell history, scratch files, and transcripts while avoiding disproportionate effort on low-value keys. Transcripts are the durable leak: they survive in the state DB and are the first thing shared when debugging.
- **Status:** Trialing — added to `Agents.local.md` as `## Credentials` on 2026-10-23 and expanded on 2026-10-23 after the follow-up audit; earliest promotion review remains 2026-10-30. Approved by Alex after re-verification on 2.1.4 (`opencode debug config` redacts the headers; `/api/config` returns them in plaintext, values not printed). De-duplication agreed: the trial states the proportionality rule but does not name `CTX7_API_KEY`, since the `## Host context` trial owns that detail — resolve the remaining overlap at promotion time.

### Trialing: minimum one-week trial window before proposing promotion

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/Agents.local.md` ("Trial and edit boundaries"), later `AGENTS.md`
- **Observed issue/evidence:** Trials were being surfaced for promotion as soon as they appeared to work. On 2026-10-23 the "Editing these instructions" trial had been live for one day when it was mentioned as ready to promote or remove. Short windows invite judging a rule by the conversation that prompted it rather than by ordinary use, which is exactly the failure mode that trial already warns about.
- **Proposed change:** Add a rule that every trial gets at least one week of real use from the date its text took effect before promotion is raised; record that date at trial start and state the earliest review date when reporting on the trial. Active harm should still be reported immediately rather than waiting out the window.
- **Expected benefit:** Trials get evaluated against varied real sessions instead of one prompting incident, and promotion conversations stop arriving prematurely.
- **Status:** Trialing — added to `Agents.local.md` on 2026-10-23; earliest promotion review 2026-10-30

### Trialing: treat `CTX7_API_KEY` as a low-value secret

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/Agents.local.md` ("Host context"), later `AGENTS.md`
- **Observed issue/evidence:** The 2026-10-23 transcript cleanup handled the Context7 key with the same severity as the GitHub PAT — both were tracked down, redacted, and accompanied by rotation advice. That is disproportionate: the Context7 key only authorises documentation lookups, and Context7's own installer leaves it in visible plaintext, so its exposure carries little risk.
- **Proposed change:** Record that `CTX7_API_KEY` is a low-value credential. Ordinary hygiene still applies (no gratuitous publishing, no committing it to shared repositories), but incidental exposure is not an incident and does not justify redaction effort or rotation.
- **Expected benefit:** Keeps caution proportionate, so effort goes to credentials that can actually write to repositories or infrastructure.
- **Status:** Trialing — added to `Agents.local.md` on 2026-10-23; earliest promotion review 2026-10-30

### Trialing: hard-link reference markdown into the Obsidian vault

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/Agents.local.md` ("Reference documents (trial)"), later `AGENTS.md`
- **Observed issue/evidence:** Alex asks for markdown reference files (setup explanations, troubleshooting steps) saved next to the related task, and wants them also reachable from their Obsidian vault without duplicating content.
- **Proposed change:** After creating such a file, also hard-link it into `/home/alex/Documents/Obsidian/Computer Reference/`.
- **Expected benefit:** One file, two locations, always in sync; the vault stays current without manual copying.
- **Status:** Trialing — added to `Agents.local.md` on 2026-10-26; earliest promotion review 2026-11-02

## Resolved

### Superseded: high-priority instruction in AGENTS.md referencing Agents.local.md

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/AGENTS.md`
- **Observed issue/evidence:** `Agents.local.md` is listed in `opencode.jsonc` `instructions`, yet its content did not reach the model context on 2026-10-19 (see the `opencode-config` memory entry recording the discrepancy). A text-level instruction in `AGENTS.md` telling the agent to read `Agents.local.md` would guarantee the overlay is seen regardless of config-based loading.
- **Proposed change:** Add a high-priority instruction near the top of `AGENTS.md` directing the agent to read/reference `Agents.local.md`.
- **Expected benefit:** Ensures the local overlay is seen even if the `instructions` config path fails to inject it.
- **Status:** Declined (superseded 2026-10-22 by the `~/` absolute-path fix in `opencode.jsonc`)

### Clarify AGENTS.md edit authorization

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/editing_AGENTS.md`
- **Observed issue/evidence:** The document said agents "may update AGENTS.md" when its criteria are met, without saying whether this grants authority to edit or only identifies a candidate. It also categorically said not to modify permission, authority, or safety instructions without explaining whether an agent may propose such changes for Alex's approval.
- **Implemented change:** Clarified that content criteria do not authorize edits, that specific approval is required before changing AGENTS.md, and that sensitive instruction changes may be proposed but not implemented without explicit approval.
- **Expected benefit:** Aligns the editing guidance with the proposal-and-approval workflow and avoids ambiguity around sensitive instruction changes.
- **Status:** Implemented

### Convert the navi expert file from subagent to skill

- **Target:** `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/agents/navi.md` → `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/skills/navi/SKILL.md`
- **Observed issue/evidence:** `navi.md` was ~240 lines of cheat-syntax reference: variables, the 4-backslash rule, optional-flag patterns, spacing constraints. That knowledge is applied *inline* while editing a `.cheat` file in the main conversation, but as a `mode: subagent` file it was only reachable by spawning a child session with fresh context, which cannot see the draft, the surrounding discussion, or Alex's preferences for the file being written. On 2026-10-26 the main agent tried to load a `navi` skill that did not exist and then guessed at navi syntax, missing the declared-vs-undeclared variable distinction and the blank-first convention. The same shape applies to `hyprland.md`, `kitty.md`, `audio.md`, `system-audio.md` and `homeassistant.md`.
- **Proposed change:** Move the body to `skills/navi/SKILL.md`, keep the existing description so discovery still works, and delete the subagent so the knowledge lives in one place.
- **Expected benefit:** Reference knowledge loads into the working context instead of costing a child session and a re-brief, which also removes the failure mode of silently not loading it at all.
- **Status:** Implemented (2026-10-26, on Alex's explicit approval; skill advertised immediately after the file appeared, `agents/navi.md` removed). The other expert agent files were deliberately left alone — whether they follow is a separate decision.

