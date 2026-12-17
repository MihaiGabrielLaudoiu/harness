[English](README.md) | [Español](README.es.md)

# ai-eval -- Regression tests for your AI agents' worldview.

[![License: AGPL-3.0](https://img.shields.io/badge/License-AGPL-3.0-lightblue.svg)](LICENSE)
[![GitHub Actions](https://github.com/MihaiGabrielLaudoiu/harness/actions/workflows/ci.yml/badge.svg)](https://github.com/MihaiGabrielLaudoiu/harness/actions/workflows/ci.yml)

---

## Quick Start

```bash
# Install
make install

# Run all checks (exit 0 = healthy)
ai-eval

# JSON output with details
ai-eval --json

# Verbose mode: show each check as it runs
ai-eval --verbose

# Record baseline for future comparisons
ai-eval --baseline

# Configure via environment variables
AI_EVAL_EVALS=~/.agents/evals AI_EVAL_MEMDIR=~/.claude/projects/*/memory ai-eval --json
```

## CLI Flags

| Flag | Shorthand | Description |
|------|-----------|-------------|
| `--help` | `-h` | Show this help and exit |
| `--version` | `-v` | Show version and exit |
| `--json` | — | Output structured JSON with summary, fails, warns, and checks |
| `--summary` | — | Print one-line summary even on success (default: silent on exit 0) |
| `--verbose` | — | Print all checks as they run (implies `--summary`) |
| `--server` | — | Run `@server` intents via SSH |
| `--transcripts` | — | Check user-correction rate in recent transcripts |
| `--baseline` | — | Record current scaffolding baseline and exit |
| `--config <path>` | — | Load configuration from file (default: `~/.config/ai-eval/config.env`) |

## Environment Variables

All configuration can be overridden via `AI_EVAL_*` environment variables:

- `AI_EVAL_EVALS` — Directory for `intents.txt` and `baseline.env`
- `AI_EVAL_MEMDIR` — Agent memory directories (glob pattern)
- `AI_EVAL_SHARED_MEM` — Cross-agent shared memory directory
- `AI_EVAL_SKILLS_SRC` — Skills source-of-truth directory
- `AI_EVAL_SKILL_DIRS` — Space-separated list of per-agent skill symlink dirs
- `AI_EVAL_INSTRUCTION_FILES` — Space-separated list of instruction files
- `AI_EVAL_SERVER` — SSH target for `@server` intents
- `AI_EVAL_TRANSCRIPTS` — Session transcripts directory
- `AI_EVAL_CORRECTION_RGX` — Regex for user-correction patterns
- `AI_EVAL_CONFIG` — Config file path (overrides `~/.config/ai-eval/config.env`)

Config file format (`~/.config/ai-eval/config.env`):
```
AI_EVAL_EVALS=~/.agents/evals
AI_EVAL_MEMDIR=~/.claude/projects/*/memory
```

## JSON Output

When invoked with `--json`, ai-eval outputs a structured JSON object:

```json
{
  "version": "1.0.0",
  "exit_code": 0,
  "summary": "healthy",
  "counts": {"fails": 0, "warns": 2, "checks": 7},
  "fails": [],
  "warns": ["no intents.txt found at ~/.agents/evals/intents.txt"],
  "checks": ["no orphaned tmp files...", "skills in sync..."]
}
```

- `exit_code`: `0` = healthy, `1` = failures present
- `summary`: One-line health summary
- `counts`: Total numbers of fails, warns, and checks
- `fails`: Array of failure messages
- `warns`: Array of warning messages
- `checks`: Array of check results (status|message format)

## Running Tests

```bash
# Run the test suite
make test

# Run shellcheck lint
make lint

# See a demonstration
make demo
```

![ai-eval demo](docs/screenshots/demo.png)

## Architecture

```mermaid
graph TD
    A[World Model] <--> B[Reality]
    A --> C[Intents]
    C --> D[Scaffolding]
    D --> E[Transcripts]
    style A fill:#f9f,stroke:#333,stroke-width:2px
    style B fill:#bbf,stroke:#333,stroke-width:2px
    style C fill:#cfb,stroke:#333,stroke-width:2px
    style D fill:#9fb,stroke:#333,stroke-width:2px
    style E fill:#bf9,stroke:#333,stroke-width:2px
    F[Boot Hook] -->|systemd delayed| G[ai-eval]
    H[SSH Server] -->|@server intents| G
```

## Layers

1. **World Model vs Reality** (Layer A): Checks MEMORY.md indexing, orphaned tmp files, absolute paths, stale memories
2. **Intents** (Layer B): Validates `intents.txt` pass/fail/@server commands
3. **Scaffolding Health** (Layer C): Checks broken symlinks, skill drift vs baseline, mandate creep
4. **Transcripts** (Layer D): Counts user corrections in recent session transcripts

## License

AGPL-3.0 © MihaiGabrielLaudoiu
