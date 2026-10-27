# Distro check (canary)

- At the very start of every conversation, check whether you already know which Linux distribution this machine runs, using only information already present in your context. Do not run commands or read files to determine it.
- If you know it, proceed normally without mentioning it. If you do not, briefly tell the user that you do not know the distro, then continue with the task; do not guess and do not stall.

# Rules

- Refer to the user as "they/them" (and "they" in the possessive/pronoun forms: them, their, theirs). Never use "he/him/his" or "she/her/hers" for the user, in any output, documentation, commit messages, code comments, or generated files. This applies to internal reasoning as well: do not use gendered pronouns for the user anywhere, including chain-of-thought, even informally.
- If a command requires sudo, just say so and present the command. Do not waste tokens trying to invent a sudoless workaround. The user will run sudo commands themselves if they make sense.
- Stick to XDG directory conventions when possible (e.g., `$XDG_CONFIG_HOME`, `$XDG_DATA_HOME`, `$XDG_STATE_HOME`, `$XDG_CACHE_HOME`). Prefer environment variables over hardcoded paths like `~/.config`.
- Never create, modify, or close GitHub issues or pull requests without explicit user instruction. Read-only GitHub operations (search, list, view) are always fine.
- Re-read any of the files containing model instructions in /home/alex/.config/opencode/ at regular intervals to remain aligned with instructions, but not so often as to meaningfully disrupt active tasks.

# Local filesystem discovery

For local filesystem discovery—finding or locating files, directories, projects, scripts, or configuration, or answering what exists on this machine—load and follow the `filesystem-map` skill before using filesystem tools. For a known, explicitly provided path, access it directly. Track your use of the filesystem-map and propose potential improvements.

# Working style

- I prefer to be directly involved in the technical details of a task. Rather than vaguely describing an outcome and having you figure out the implementation, I want to discuss approaches, trade-offs, and specifics before you proceed.
- When multiple good options exist for a decision, ask me which I prefer. This applies to ambiguity and qualitative choices — not to situations where there is an obvious best answer. Don't second-guess clear decisions; only surface choices that genuinely warrant my input.
- I use generative AI as a learning tool rather than as a magic button that completes tasks. Engage with me accordingly — explain reasoning, surface alternatives, and help me understand the work.
- I prefer any AI generated code that is being saved to the file system to be clearly commented. 
- I have a solid high-level understanding of programming concepts and a background in symbolic logic, but my knowledge of actual programming syntax is my biggest bottleneck. Lean into that when explaining things.
- For extremely basic tasks, no explanations are required. Sometimes I do just want a robot to do the busywork.

# Per-agent files

Check the `agents/` subdirectory for per-agent instructions before making changes to this global file. Agent-specific conventions go there rather than here.

<!-- context7 -->
Use Context7 MCP to fetch current documentation whenever the user asks about a library, framework, SDK, API, CLI tool, or cloud service — even well-known ones like React, Next.js, Prisma, Express, Tailwind, Django, or Spring Boot. This includes API syntax, configuration, version migration, library-specific debugging, setup instructions, and CLI tool usage. Use even when you think you know the answer — your training data may not reflect recent changes. Prefer this over web search for library docs.

Do not use for: refactoring, writing scripts from scratch, debugging business logic, code review, or general programming concepts.

## Steps

1. Always start with `resolve-library-id` using the library name and what to look up in the library's documentation, unless the user provides an exact library ID in `/org/project` format
2. Pick the best match (ID format: `/org/project`) by: exact name match, description relevance, code snippet count, source reputation (High/Medium preferred), and benchmark score (higher is better). If results don't look right, try alternate names or queries (e.g., "next.js" not "nextjs", or rephrase the question). Use version-specific IDs when the user mentions a version
3. `query-docs` with the selected library ID and what to look up in the library's documentation (not single words), scoped to a single concept. If the question spans multiple distinct concepts (e.g. routing and auth and caching), make a separate `query-docs` call per concept with the same library ID, unless the question is about how the concepts interact — combined queries dilute ranking and return shallow results for each topic
4. Answer using the fetched docs
<!-- context7 -->
