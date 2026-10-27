---
name: filesystem-map
description: Use when a task requires local filesystem discovery—finding files, directories, projects, scripts, or configs, answering what exists on this machine, or using the fsmap tool.
---

# Local Filesystem Map

Use the machine's prebuilt filesystem index for discovery. It is cheaper than walking the filesystem and records which areas are bulk, vendored, dormant, or not indexed. The `fsmap` tool queries this index.

## Call it directly

`fsmap` is a native tool, not a Code Mode tool. Call it as `fsmap`; do not reach for it as `tools.fsmap` inside `execute`.

- The plugin registers it with `codemode: false` (`~/.config/opencode/plugins/fsmap.ts`), which keeps it on the direct tool list and out of the `execute` runtime.
- Consequently `search()` inside `execute` will never list it, and `tools.fsmap(...)` fails with `Unknown tool 'fsmap'`. That error means "wrong channel", not "broken install": retry as a direct call rather than concluding the index is unavailable.

## Start with the right view

- For broad questions about what exists on the machine, read `${XDG_CONFIG_HOME:-$HOME/.config}/opencode/map/overview.md` first.
- Use `fsmap where <glob>` to locate paths by name; `role=` can filter results.
- Use `fsmap what <path>` to inspect one indexed path, including its role, description, and repository metadata.
- Use `fsmap find <terms>` to search path names and extracted descriptions.
- Use `fsmap repos` or `fsmap scripts` to find repositories or executables.
- Use `fsmap changed [days]` or `fsmap stale [days]` for recent changes or dormant configuration.

Prefer these views over `ls`, `find`, `du`, or `tree` for discovery. Once a path is identified, read the actual file when its contents matter.

## Treat index data according to its freshness

- **Shape is authoritative:** indexed directory layout, file counts, which paths exist, and recorded repository remote/HEAD metadata.
- **Content is a lead:** descriptions are heuristics extracted from file headers and command usage. Verify them against the actual file before acting on them.
- **Live state is not cached:** which file is loaded, the current Git HEAD, running processes, and whether a daemon is active must be checked directly.

## Interpret roles and matches

- `role=stale` means untouched for 90+ days. This is evidence of disuse, not proof; write-once configuration for active applications may also be stale. Never recommend deletion based on this role alone.
- `role=artifact` marks build or vendored content such as `node_modules`, `target`, `dist`, or `.git`.
- `role=noise` marks bulk content that should not be searched for ordinary discovery.
- `role=unindexed` marks content that exists but was deliberately not walked.
- `where` globs match as substrings because indexed paths are absolute. For example, `hypr*` matches any path containing `hypr`; it is not anchored to the beginning of the path.

## Maintenance and annotations

- Run `fsmap refresh` after large filesystem changes. The index can also be rebuilt with `fsmap-index.py build`; a systemd timer refreshes it daily at 04:17.
- The index database is at `${XDG_DATA_HOME:-$HOME/.local/share}/opencode/fsmap/index.db`.
- `fsmap note <path> <text>` queues a proposed durable fact for user review. The queue is pending, not part of the established map; do not present queued notes as confirmed facts.
