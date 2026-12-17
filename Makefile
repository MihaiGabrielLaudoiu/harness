.PHONY: all test lint demo install clean help

all: help

install:
	@echo "Installing ai-eval harness..."
	@chmod +x bin/ai-eval
	@mkdir -p ~/.config/ai-eval
	@echo "Config directory ~/.config/ai-eval ready"
	@echo "Run 'make demo' to see a demonstration."
	@echo "Run 'make test' to run the test suite."
	@echo "Run 'make lint' to check shell compliance."

test:
	@echo "Running ai-eval test suite..."
	@bash /tmp/harness-polish/tests/run.sh
	@echo ""
	@echo "Test suite complete."

lint:
	@echo "Running shellcheck on bin/ai-eval..."
	@shellcheck -e sc2034,sc2154 bin/ai-eval || true
	@echo "Shellcheck complete."

demo: install
	@echo "=== ai-eval Demo ==="
	@echo ""
	@mkdir -p /tmp/demo_fixture/memory/project1 /tmp/demo_fixture/shared
	@echo "# Memory Index" > /tmp/demo_fixture/memory/project1/MEMORY.md
	@echo "- [user_profile.md](user_profile.md)" >> /tmp/demo_fixture/memory/project1/MEMORY.md
	@echo "- [orphan_file.md](orphan_file.md)" >> /tmp/demo_fixture/memory/project1/MEMORY.md
	@echo "type: user" > /tmp/demo_fixture/memory/project1/user_profile.md
	@echo "type: reference" > /tmp/demo_fixture/memory/project1/orphan_file.md
	@mkdir -p /tmp/demo_fixture/shared
	@touch /tmp/demo_fixture/memory/project1/.tmp.orphan
	@echo "--- Running ai-eval --verbose ---"
	@AI_EVAL_EVALS=/tmp/demo_fixture AI_EVAL_MEMDIR=/tmp/demo_fixture/memory AI_EVAL_SHARED_MEM=/tmp/demo_fixture/shared AI_EVAL_SKILLS_SRC=/dev/null AI_EVAL_SKILL_DIRS=/dev/null AI_EVAL_INSTRUCTION_FILES=/dev/null /tmp/harness-polish/bin/ai-eval --verbose 2>&1
	@echo ""
	@echo "--- Running ai-eval --json ---"
	@AI_EVAL_EVALS=/tmp/demo_fixture AI_EVAL_MEMDIR=/tmp/demo_fixture/memory AI_EVAL_SHARED_MEM=/tmp/demo_fixture/shared AI_EVAL_SKILLS_SRC=/dev/null AI_EVAL_SKILL_DIRS=/dev/null AI_EVAL_INSTRUCTION_FILES=/dev/null /tmp/harness-polish/bin/ai-eval --json 2>&1
	@echo ""
	@rm -rf /tmp/demo_fixture

clean:
	@rm -rf /tmp/harness-polish/test_dir /tmp/demo_fixture /tmp/ai-eval-test.json
	@echo "Cleanup complete."

help:
	@echo "Makefile targets for ai-eval harness:"
	@echo "  all         - Show this help (default)"
	@echo "  install     - Install/prepare the harness"
	@echo "  test        - Run the test suite"
	@echo "  lint        - Run shellcheck on bin/ai-eval"
	@echo "  demo        - Show a demonstration of ai-eval"
	@echo "  clean       - Clean up temporary files"
	@echo "  help        - Show this help message"
