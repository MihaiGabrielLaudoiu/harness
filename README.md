# harness

**Regression tests for your AI agents' worldview.**

I run three AI agents (Claude Code, Kimi, and a self-hosted Telegram/voice agent) that administer my Arch desktop and an Ubuntu homelab with ~30 containers — autonomously, every day. This repo is the harness that keeps them honest: a shared memory architecture, decisions encoded as executable assertions, and a regression eval that runs at boot and tells me when the agents' model of the world has drifted from reality.

Everyone can demo an agent that works once. The hard part is an agent that still works in month six, after the kernel updated, a service silently died, and the "facts" in its memory went stale. That's harness engineering.

## The problem

Agents with persistent memory accumulate *beliefs*: "the VPN is disabled for latency", "the tunnel service is running", "there are no API keys in my memory files". Reality drifts. Files get renamed, services fail on boot, a driver update breaks a tuning script. The agent keeps acting on a world model that is quietly wrong — and you only notice when something breaks.

## The pieces

### 1. Decisions as assertions (`evals/intents.txt`)

Every time an agent and I make a decision with observable state, we append one line:

```
zerotier must be off (latency) :: ! systemctl is-active --quiet zerotier-one
nic tuning service active      :: systemctl is-active --quiet nic-gaming-tune.service
no AI co-author trailers       :: ! git log --since="30 days ago" --format=%B | grep -q "Co-Authored-By"
no API keys leaked to memory   :: ! grep -rq "$KEY_FRAGMENT" ~/agent-memories/
```

A decision that isn't asserted will silently un-happen. A decision that is asserted becomes a permanent regression test. Delete lines when the decision no longer applies — the file *is* the current policy.

### 2. The eval (`bin/ai-eval`)

A single bash script, no framework. It checks four layers:

- **A. World model vs reality** — memory index integrity (every indexed memory file exists, every file is indexed), orphaned tmp files from failed atomic writes, absolute paths cited in memories still exist, old memories that claim live state ("running", "active", "pending") get flagged for re-verification.
- **B. Intents** — every decision-assertion from `intents.txt`, locally and over SSH on the server.
- **C. Scaffolding health** — broken skill symlinks, drift between the skills source-of-truth and each agent's skill dir, scripts referenced in agent instructions that no longer exist, and **scaffolding creep vs a recorded baseline**: if mandate-language (MUST/ALWAYS/NEVER) in skills grows, or the instructions file grows +20%, it warns. The Bitter Lesson applied to your own config: alert when the scaffolding *grows*.
- **D. Correction rate** — greps the last 14 days of session transcripts for user-correction patterns ("no, not that", "I already told you"). Noisy, directional — you compare the trend, not the number.

Exit 0 means healthy. Anything else prints only the failures.

### 3. The boot hook (`hooks/post-boot-ai-eval.sh`)

At boot, run the eval in the background (delayed — systemd is still retrying services in the first seconds, and eager evals produce false positives) and fire a desktop notification only if something failed. Silence means healthy.

### 4. Typed memory with an index (`docs/memory-architecture.md`)

Memories are markdown files with typed frontmatter (`user`, `feedback`, `project`, `reference`), indexed by a single `MEMORY.md` that is always in context. Feedback memories record *why*, not just the rule, so the agent can judge edge cases. Cross-agent facts live in one shared file all agents read on demand. Live state (container status, service health) is **banned from memory** — it must be checked against reality every time.

### 5. Scaffolding policy (`docs/scaffolding-policy.md`)

Skills and instructions may encode facts, preferences, missing capabilities, and verification loops — **never "how to think"**. When the underlying model improves, re-audit assuming *less* scaffolding is needed. Test by deletion. I cut my skills from 56 to 15 and quality went up.

## What it has caught (real examples)

- Orphaned `*.tmp.*` files from a failed atomic memory write — the agent believed a memory was saved; it wasn't.
- A NIC tuning service that broke after a driver update rejected a previously-ignored `ethtool` parameter — my latency tuning had silently stopped applying at boot.
- An SSH hardening drop-in that was *decided* in one session and never actually created in the next — caught by the intent assertion the same day.
- Instruction-file bloat: +20% growth warnings that triggered a config diet.

## Setup

```bash
cp evals/intents.example.txt evals/intents.txt   # start your own policy file
$EDITOR bin/ai-eval                               # set paths at the top
bin/ai-eval --baseline                            # record scaffolding baseline
bin/ai-eval                                       # run
```

Requires bash 5.x. The SSH checks (`@server` prefix) run only with `--server`.

## Philosophy

- **One source of truth** per fact; everything else is a pointer.
- **Memory is for durable facts.** Live state gets checked, never remembered.
- **Every decision with observable state becomes an assertion** the day it's made.
- **Scaffolding is a liability**, not an asset. Measure it, baseline it, alert on growth.

---

Built by [Mihai Gabriel Laudoiu](https://laudoiu.com) — I make AI agents work every day, not just in the demo.
