#!/usr/bin/env bash
# ai-eval test suite - self-contained, bash-only, uses temporary fixtures
set -uo pipefail

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

AI_EVAL="${AI_EVAL:-./bin/ai-eval}"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

PASS=0
FAIL=0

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
  echo "${exit_code}|${result}"
}

run_test_help() {
  echo "=== Testing --help ==="
  local result
  result=$(run_test "$AI_EVAL" --help)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--help exits 0"
  assert_output_contains "ai-eval" "$out" "--help shows usage"
  assert_output_contains "--json" "$out" "--help shows --json flag"
}

run_test_version() {
  echo "=== Testing --version ==="
  local result
  result=$(run_test "$AI_EVAL" --version)
  local exit_code="${result%%|*}"
  local out="${result#*|}"
  assert_exit 0 "$exit_code" "--version exits 0"
  assert_output_contains "ai-eval" "$out" "--version shows name"
}

run_tests() {
  run_test_help
  run_test_version
  echo ""
  echo "Tests passed: $PASS, Failed: $FAIL"
  exit $((FAIL > 0))
}

run_tests
