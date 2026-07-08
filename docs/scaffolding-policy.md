# Scaffolding policy (the Bitter Lesson, applied to your own config)

Every skill, instruction file, and custom tool you add to an agent is scaffolding. Scaffolding is a **liability with a maintenance cost**, not an asset — the model improves every few months; your scaffolding doesn't.

## What scaffolding MAY encode

- **Facts about this environment** the model can't know (hostnames, ports, where backups live)
- **User preferences** (commit style, language, tone)
- **Capabilities the model lacks** (a wrapper for an API it can't reach)
- **Verification loops** (run this test suite, check this screenshot, run ai-eval)

## What scaffolding may NEVER encode

- **"How to think"** — workflows, phase mandates, methodology, step-by-step procedures the model could derive itself. If your skill says "ALWAYS do X before Y", ask whether a capable model actually needs to be told.

## Enforcement (measured, not vibes)

`ai-eval` records a baseline and warns when scaffolding **grows**:

- count of mandate words (MUST / ALWAYS / NEVER / STOP) across all skills
- total lines of instruction files (+20% triggers a warning)
- number of skills

Growth is the smell. New model release = re-audit assuming *less* is needed, not more.

## Test by deletion

Remove a scaffold. Run a real task. Did quality drop?

- If no: it was dead weight. Leave it deleted.
- If yes: it earned its place. Put it back and note why.

I ran this on my own setup and went from **56 skills to 15** — quality went up, because the model stopped being railroaded by stale instructions and the context stopped drowning in boilerplate.

## Before adding any MCP server or bespoke tool

Ask: can Bash plus the model already do this? A tool that wraps `curl` is a tool the model didn't need. Every tool schema you add is context spent on every single turn, forever.
