#!/usr/bin/env bash
# ai-eval test suite - self-contained, bash-only, uses temporary fixtures
set -uo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

AI_EVAL="${AI_EVAL:-/tmp/harness-polish/bin/ai-eval}"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

PASS=0

assert_exit() {
  local expected=$1
  local actual=$2
  local desc=$3
  if [[ $actual -eq $expected ]]; then
    echo -e "${GREEN}PASS${NC}: $desc (exit $actual)"
    ((PASS++)) || true
  else
    echo -e "${RED}FAIL${NC}: $desc (expected exit $expected, got $actual)"
    ((FAIL++)) || true
  fi
}

assert_output_contains() {
  local expected=$1
  local actual=$2
  local desc=$3
  if [[ "$actual" == *"$expected"* ]]; then
    echo -e "${GREEN}PASS${NC}: $desc"
    ((PASS++)) || true
  else
    echo -e "${RED}FAIL${NC}: $desc"
    echo "  Expected to contain: $expected"
    echo "  Actual output: $actual"
    ((FAIL++)) || true
  fi
}

assert_json_field() {
  local json=$1
  local field=$2
  local expected=$3
  local desc=$4
  local flat_json
  flat_json=$(echo "$json" | tr -d '\n' | tr -s ' ')
  if [[ "$field" == *"."* ]]; then
    local parent="${field%.*}"
    local child="${field#*.}"
    local val
    val=$(echo "$flat_json" | grep -o "\"$parent\":\{[^}]*\"$child\":\"[^\"]*\"" | cut -d: -f2- | tr -d '"' | xargs)
    if [[ -z "$val" ]]; then
      val=$(echo "$flat_json" | grep -o "\"$child\":[^,}]*" | cut -d: -f2- | tr -d '"' | xargs)
    fi
  else
    val=$(echo "$flat_json" | grep -o "\"$field\":[^,}]*" | cut -d: -f2- | tr -d '"' | xargs)
  fi
  if [[ "$val" == "$expected" ]]; then
    echo -e "${GREEN}PASS${NC}: $desc ($field=$val)"
    ((PASS++)) || true
  else
    echo -e "${RED}FAIL${NC}: $desc (expected $field=$expected, got $field=$val)"
    ((FAIL++)) || true
  fi
}

# Helper to run ai-eval with env vars and capture both output and exit code
run_test() {
  local env_vars=()
  local cmd=()
  local parsing_env=1
  for arg in "$@"; do
    if [[ $parsing_env -eq 1 && "$arg" == *=* && ! "$arg" == *" "* ]]; then
      env_vars+=("$arg")
    else
      parsing_env=0
      cmd+=("$arg")
    fi
  done
  local result
  if [[ ${#env_vars[@]} -gt 0 ]]; then
    result=$(env "${env_vars[@]}" "${cmd[@]}" 2>&1) || true
  else
    result=$("${cmd[@]}" 2>&1) || true
  fi
  local exit_code=$?
  # Split on first pipe: exit_code|output
  local exit_code_part="${result%%|*}"
  local output_part="${result#*|}"
  echo "${exit_code_part}|${output_part}"
}

# ============================================================================
# Help and version tests
# ============================================================================
  echo "=== Testing --help ==="
  local result
  result=$(run_test "$AI_EVAL" --help)
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--help exits 0"
  assert_output_contains "ai-eval" "$out" "--help shows usage"
  assert_output_contains "--json" "$out" "--help shows --json flag"
  assert_output_contains "--config" "$out" "--help shows --config flag"
}

() {
  echo "=== Testing --version ==="
  local result
  result=$(run_test "$AI_EVAL" --version)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--version exits 0"
  assert_output_contains "ai-eval" "$out" "--version shows name"
}

# ============================================================================
# JSON output tests
# ============================================================================
run_test_json() {
  echo "=== Testing --json output ==="
  local result
  result=$(run_test AI_EVAL_EVALS=/dev/null AI_EVAL_MEMDIR=/dev/null AI_EVAL_SHARED_MEM=/dev/null AI_EVAL_SKILLS_SRC=/dev/null AI_EVAL_SKILL_DIRS=/dev/null AI_EVAL_INSTRUCTION_FILES=/dev/null "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--json exits 0 (even with warnings)"
  assert_output_contains '"version"' "$out" "JSON has version"
  assert_output_contains '"exit_code"' "$out" "JSON has exit_code"
  assert_output_contains '"summary"' "$out" "JSON has summary"
  assert_output_contains '"counts"' "$out" "JSON has counts"
  assert_output_contains '"fails"' "$out" "JSON has fails array"
  assert_output_contains '"warns"' "$out" "JSON has warns array"
  assert_output_contains '"checks"' "$out" "JSON has checks array"
}

# ============================================================================
# Summary tests
# ============================================================================
run_test_summary() {
  echo "=== Testing --summary ==="
  local result
  result=$(run_test AI_EVAL_EVALS=/dev/null AI_EVAL_MEMDIR=/dev/null AI_EVAL_SHARED_MEM=/dev/null AI_EVAL_SKILLS_SRC=/dev/null AI_EVAL_SKILL_DIRS=/dev/null AI_EVAL_INSTRUCTION_FILES=/dev/null "$AI_EVAL" --summary)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--summary exits 0"
  assert_output_contains "warning" "$out" "--summary shows warnings"
}

# ============================================================================
# Config file tests
# ============================================================================
run_test_config_file() {
  echo "=== Testing --config file ==="
  local config="$TEST_DIR/test_config.env"
  cat > "$config" <<'EOF'
AI_EVAL_EVALS=/nonexistent/evals
AI_EVAL_MEMDIR=/nonexistent/memory
AI_EVAL_SHARED_MEM=/nonexistent/shared
AI_EVAL_SKILLS_SRC=/nonexistent/skills
AI_EVAL_SKILL_DIRS=/nonexistent/skill_dir
AI_EVAL_INSTRUCTION_FILES=/nonexistent/CLAUDE.md
AI_EVAL_SERVER=user@test
AI_EVAL_TRANSCRIPTS=/nonexistent/transcripts
EOF
  local result
  result=$(run_test "$AI_EVAL" --config "$config" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--config exits 0"
  assert_output_contains "no intents.txt found at /nonexistent/evals/intents.txt" "$out" "Config paths used"
}

# ============================================================================
# Environment variable tests
# ============================================================================
run_test_env_vars() {
  echo "=== Testing environment variables ==="
  local result
  result=$(run_test AI_EVAL_EVALS=/tmp/nonexistent \
        AI_EVAL_MEMDIR=/tmp/nonexistent \
        AI_EVAL_SHARED_MEM=/tmp/nonexistent \
        AI_EVAL_SKILLS_SRC=/tmp/nonexistent \
        AI_EVAL_SKILL_DIRS=/tmp/nonexistent \
        AI_EVAL_INSTRUCTION_FILES=/tmp/nonexistent \
        AI_EVAL_SERVER=user@test \
        AI_EVAL_TRANSCRIPTS=/tmp/nonexistent \
        "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "Env vars work"
  assert_output_contains "no intents.txt found at /tmp/nonexistent/intents.txt" "$out" "Env var paths used"
}

# ============================================================================
# Layer A: World model vs reality
# ============================================================================
setup_fixture_A() {
  local fixture=$1
  mkdir -p "$fixture/memory/project1"
  mkdir -p "$fixture/shared"

  # Valid MEMORY.md with indexed files
  cat > "$fixture/memory/project1/MEMORY.md" <<'EOF'
# Memory Index
- [user_profile.md](user_profile.md)
- [feedback_testing.md](feedback_testing.md)
EOF
  echo "type: user" > "$fixture/memory/project1/user_profile.md"
  echo "type: feedback" > "$fixture/memory/project1/feedback_testing.md"

  # Orphaned tmp file (should FAIL)
  echo "tmp" > "$fixture/memory/project1/.tmp.orphan123"

  # Missing file referenced in MEMORY.md (should FAIL)
  cat > "$fixture/memory/project1/MEMORY.md" <<'EOF'
# Memory Index
- [user_profile.md](user_profile.md)
- [missing.md](missing.md)
EOF

  # Unindexed file (should WARN)
  echo "type: reference" > "$fixture/memory/project1/unindexed.md"

  # Absolute path that doesn't exist (should WARN)
  echo "See ~/nonexistent/path for details" > "$fixture/memory/project1/with_path.md"
  echo "type: reference" > "$fixture/shared/with_path2.md"
  echo "See /nonexistent/absolute for details" >> "$fixture/shared/with_path2.md"

  # Old memory claiming live state (should WARN if >45 days)
  echo "type: reference
current state: running" > "$fixture/memory/project1/old_running.md"
  touch -d "60 days ago" "$fixture/memory/project1/old_running.md"
}

run_test_layer_A() {
  echo "=== Testing Layer A: World model ==="
  local fixture="$TEST_DIR/layer_A"
  setup_fixture_A "$fixture"

  local result
  result=$(run_test AI_EVAL_MEMDIR="$fixture/memory/project1" \
        AI_EVAL_SHARED_MEM="$fixture/shared" \
        AI_EVAL_EVALS=/dev/null \
        AI_EVAL_SKILLS_SRC=/dev/null \
        AI_EVAL_SKILL_DIRS=/dev/null \
        AI_EVAL_INSTRUCTION_FILES=/dev/null \
        "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 1 "$exit_code" "Layer A: exits 1 on failures"
  assert_json_field "$out" "counts.fails" "2" "Layer A: 2 failures (orphaned tmp + missing file)"
  assert_output_contains "orphaned tmp" "$out" "Layer A: detects orphaned tmp"
  assert_output_contains "MEMORY.md points to missing file" "$out" "Layer A: detects missing indexed file"
  assert_output_contains "memory not indexed in MEMORY.md: unindexed.md" "$out" "Layer A: warns on unindexed file"
  assert_output_contains "path cited in memory does not exist" "$out" "Layer A: warns on nonexistent paths"
  assert_output_contains "old_running.md" "$out" "Layer A: warns on old memory with live state"
}

# ============================================================================
# Layer B: intents.txt
# ============================================================================
setup_fixture_B() {
  local fixture=$1
  mkdir -p "$fixture/evals"
  cat > "$fixture/evals/intents.txt" <<'EOF'
# Test intents
passing intent :: true
failing intent :: false
@server server intent :: true
# comment line

another passing :: echo ok
EOF
}

run_test_layer_B() {
  echo "=== Testing Layer B: Intents ==="
  local fixture="$TEST_DIR/layer_B"
  setup_fixture_B "$fixture"

  # Test passing intents
  local result
  result=$(run_test AI_EVAL_EVALS="$fixture/evals" \
        AI_EVAL_MEMDIR=/dev/null \
        AI_EVAL_SHARED_MEM=/dev/null \
        AI_EVAL_SKILLS_SRC=/dev/null \
        AI_EVAL_SKILL_DIRS=/dev/null \
        AI_EVAL_INSTRUCTION_FILES=/dev/null \
        "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 1 "$exit_code" "Layer B: exits 1 on failing intent"
  assert_json_field "$out" "counts.fails" "1" "Layer B: 1 failure (failing intent)"
  assert_output_contains "failing intent" "$out" "Layer B: detects failing intent"
  assert_output_contains "passing intent" "$out" "Layer B: passes passing intent"

  # Test @server intents (skipped without --server)
  assert_output_contains "server intent" "$out" "Layer B: server intent present in checks (skipped)"
}

run_test_layer_B_server() {
  echo "=== Testing Layer B: @server intents ==="
  local fixture="$TEST_DIR/layer_B"
  setup_fixture_B "$fixture"

  # With --server, @server intents should run (and fail since no SSH)
  local result
  result=$(run_test AI_EVAL_EVALS="$fixture/evals" \
        AI_EVAL_SERVER=user@localhost \
        --server "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 1 "$exit_code" "Layer B server: exits 1 on SSH failure"
}

# ============================================================================
# Layer C: Scaffolding health
# ============================================================================
setup_fixture_C() {
  local fixture=$1
  mkdir -p "$fixture/skills_src/skill1"
  mkdir -p "$fixture/skills_src/skill2"

  # Skill files with mandates
  echo "MUST do this" > "$fixture/skills_src/skill1/main.md"
  echo "ALWAYS do that" > "$fixture/skills_src/skill2/main.md"

  # Valid symlink
  ln -s "$fixture/skills_src/skill1" "$fixture/skill_dir/skill1"

  # Broken symlink (should FAIL)
  ln -s "$fixture/skills_src/nonexistent" "$fixture/skill_dir/broken_link"

  # Baseline file
  cat > "$fixture/evals/baseline.env" <<'EOF'
BASE_MANDATES=5
BASE_INSTRUCTION_LINES=100
BASE_SKILLS=2
BASE_DATE=2026-01-01
EOF

  # Instruction files with mandate words
  mkdir -p "$fixture/instructions"
  cat > "$fixture/instructions/CLAUDE.md" <<'EOF'
# Instructions
MUST do this
ALWAYS do that
NEVER do this
STOP doing that
Some normal line
Another normal line
EOF
}

run_test_layer_C() {
  echo "=== Testing Layer C: Scaffolding ==="
  local fixture="$TEST_DIR/layer_C"
  mkdir -p "$fixture/skill_dir"
  setup_fixture_C "$fixture"

  # Test broken symlinks + drift
  local result
  result=$(run_test AI_EVAL_SKILLS_SRC="$fixture/skills_src" \
        AI_EVAL_SKILL_DIRS="$fixture/skill_dir" \
        AI_EVAL_INSTRUCTION_FILES="$fixture/instructions/CLAUDE.md" \
        AI_EVAL_EVALS=/dev/null \
        AI_EVAL_MEMDIR=/dev/null \
        AI_EVAL_SHARED_MEM=/dev/null \
        "$AI_EVAL" --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 1 "$exit_code" "Layer C: exits 1 on broken symlinks"
  assert_json_field "$out" "counts.fails" "1" "Layer C: 1 failure (broken symlink)"
  assert_output_contains "broken symlinks" "$out" "Layer C: detects broken symlinks"
  assert_output_contains "skills drift" "$out" "Layer C: detects skills drift"

  # Test stable scaffolding (no new growth)
  cat > "$fixture/evals/baseline.env" <<'EOF'
BASE_MANDATES=2
BASE_INSTRUCTION_LINES=6
BASE_SKILLS=2
BASE_DATE=2026-01-01
EOF
  result=$(run_test AI_EVAL_SKILLS_SRC="$fixture/skills_src" \
        AI_EVAL_SKILL_DIRS="$fixture/skill_dir" \
        AI_EVAL_INSTRUCTION_FILES="$fixture/instructions/CLAUDE.md" \
        AI_EVAL_EVALS=/dev/null \
        AI_EVAL_MEMDIR=/dev/null \
        AI_EVAL_SHARED_MEM=/dev/null \
        "$AI_EVAL" --json)
  exit_code="${result%%|*}"
  out="${result#*|}"
  assert_exit 0 "$exit_code" "Layer C: exits 0 when stable (no new growth)"
  assert_output_contains "stable" "$out" "Layer C: reports stable scaffolding"
}

# ============================================================================
# Layer D: Transcripts
# ============================================================================
setup_fixture_D() {
  local fixture=$1
  mkdir -p "$fixture/transcripts/project1"
  # Recent transcript with corrections
  cat > "$fixture/transcripts/project1/session1.jsonl" <<'EOF'
{"role": "user", "content": "no, not that"}
{"role": "assistant", "content": "OK"}
{"role": "user", "content": "I already told you to stop"}
EOF
  # Old transcript (should not count)
  cat > "$fixture/transcripts/project1/old.jsonl" <<'EOF'
{"role": "user", "content": "don't do that"}
EOF
  touch -d "30 days ago" "$fixture/transcripts/project1/old.jsonl"
}

run_test_layer_D() {
  echo "=== Testing Layer D: Transcripts ==="
  local fixture="$TEST_DIR/layer_D"
  setup_fixture_D "$fixture"

  local result
  result=$(run_test AI_EVAL_TRANSCRIPTS="$fixture/transcripts" \
        AI_EVAL_EVALS=/dev/null \
        AI_EVAL_MEMDIR=/dev/null \
        AI_EVAL_SHARED_MEM=/dev/null \
        AI_EVAL_SKILLS_SRC=/dev/null \
        AI_EVAL_SKILL_DIRS=/dev/null \
        AI_EVAL_INSTRUCTION_FILES=/dev/null \
        "$AI_EVAL" --transcripts --json)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "Layer D: exits 0 (info only)"
  assert_output_contains "user corrections in transcripts (14d): 3" "$out" "Layer D: counts 3 corrections in recent files"
  assert_output_contains "transcript correction count: 3" "$out" "Layer D: records check"
  assert_output_contains "old.jsonl" "$out" "Layer D: old files not counted"
}

# ============================================================================
# Baseline tests
# ============================================================================
run_test_baseline() {
  echo "=== Testing --baseline ==="
  local fixture="$TEST_DIR/baseline_test"
  mkdir -p "$fixture/evals" "$fixture/skills_src/skill1" "$fixture/instructions"
  echo "MUST test" > "$fixture/skills_src/skill1/main.md"
  echo "normal line" > "$fixture/instructions/CLAUDE.md"

  local result
  result=$(run_test AI_EVAL_EVALS="$fixture/evals" \
        AI_EVAL_SKILLS_SRC="$fixture/skills_src" \
        AI_EVAL_INSTRUCTION_FILES="$fixture/instructions/CLAUDE.md" \
        AI_EVAL_MEMDIR=/dev/null \
        AI_EVAL_SHARED_MEM=/dev/null \
        AI_EVAL_SKILL_DIRS=/dev/null \
        "$AI_EVAL" --baseline)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--baseline exits 0"
  assert_output_contains "Baseline recorded at" "$out" "--baseline records baseline"
  assert_output_contains "BASE_MANDATES=1" "$out" "--baseline counts mandates"
  assert_output_contains "BASE_INSTRUCTION_LINES=1" "$out" "--baseline counts instruction lines"
  assert_output_contains "BASE_SKILLS=1" "$out" "--baseline counts skills"
}

# ============================================================================
# Exit code tests
# ============================================================================
run_test_exit_codes() {
  echo "=== Testing exit codes ==="
  # Healthy (no failures)
  local result
  result=$(run_test AI_EVAL_EVALS=/tmp/nonexistent \
        AI_EVAL_MEMDIR=/tmp/nonexistent \
        AI_EVAL_SHARED_MEM=/tmp/nonexistent \
        AI_EVAL_SKILLS_SRC=/tmp/nonexistent \
        AI_EVAL_SKILL_DIRS=/tmp/nonexistent \
        AI_EVAL_INSTRUCTION_FILES=/tmp/nonexistent \
        "$AI_EVAL")
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "Exit 0 when healthy (only warnings)"

  # With failure (orphaned tmp)
  local fixture="$TEST_DIR/exit_test"
  mkdir -p "$fixture/memory"
  echo "tmp" > "$fixture/memory/.tmp.orphan"
  result=$(run_test AI_EVAL_MEMDIR="$fixture/memory" \
        AI_EVAL_SHARED_MEM=/tmp/nonexistent \
        AI_EVAL_EVALS=/tmp/nonexistent \
        AI_EVAL_SKILLS_SRC=/tmp/nonexistent \
        AI_EVAL_SKILL_DIRS=/tmp/nonexistent \
        AI_EVAL_INSTRUCTION_FILES=/tmp/nonexistent \
        "$AI_EVAL")
  exit_code="${result%%|*}"
  out="${result#*|}"
  assert_exit 1 "$exit_code" "Exit 1 when failures present"
}

# ============================================================================
# Main test runner
# ============================================================================

main
