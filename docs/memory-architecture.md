# Typed memory with an always-loaded index

How three agents (Claude Code, Kimi, a self-hosted Telegram agent) share one brain without stepping on each other.

## Layout

```
agent-memory/
├── MEMORY.md              # index — ALWAYS in context, one line per memory
├── user_profile.md        # type: user
├── feedback_testing.md    # type: feedback
├── project_voice.md       # type: project
└── server_homelab.md      # type: reference

shared-memory/
└── SESSION_MEMORY.md      # cross-agent durable facts, read ON DEMAND
```

## Rules that make it work

1. **The index is not a memory.** `MEMORY.md` holds one ~150-char line per memory file. It's always loaded; the files are read only when relevant. This caps the always-paid context cost.

2. **Typed frontmatter.** Every memory declares `type: user | feedback | project | reference`. Feedback memories must record the **why** ("we got burned when mocked tests passed but the prod migration failed"), not just the rule — the why lets the agent judge edge cases instead of cargo-culting.

3. **Durable facts only.** Container status, service health, versions — banned. Live state is checked against reality (`docker ps`, `ssh`, `git`) every single time. A memory that says "X is running" is a lie with a timestamp.

4. **Shared memory is read on demand,** not at session start. Reading everything at boot is context bloat; the agent pulls the shared file when resuming project work or picking up a handoff.

5. **Memories decay.** The eval flags memories >45 days old that claim live state. Stale memories get re-verified against reality, then updated or deleted — never trusted.

6. **Verification before recommendation.** A memory that names a file, flag, or function is a claim it existed *when written*. Before acting on it, the agent greps for it. "The memory says X exists" ≠ "X exists now".

## Why an index instead of RAG

At this scale (tens of memories, one user) semantic search is over-engineering. A human-readable index the agent scans in-context is simpler, debuggable, and versionable in git. Add retrieval when you have thousands of memories, not before. (See scaffolding-policy.md — the same Bitter Lesson applies to memory infrastructure.)

## Failure modes we actually hit

- **Failed atomic writes** leaving `*.tmp.*` orphans — the agent believed a memory was saved; the rename never happened. Now a boot-time eval check.
- **Index drift** — memory files not referenced in the index (invisible to future sessions) or index entries pointing at deleted files. Checked bidirectionally.
- **Confident staleness** — a 60-day-old memory asserting a service "is running" after the service had been retired for weeks.
