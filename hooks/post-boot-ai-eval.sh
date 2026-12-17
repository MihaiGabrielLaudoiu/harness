#!/usr/bin/env bash
# Harness regression check at boot — only bothers you if something fails.
# Runs in the background with a delay: right after boot, systemd is still
# retrying services (e.g. tunnels that need the network up) and an eager
# eval produces false positives.
if [[ -x "$HOME/bin/ai-eval" ]]; then
  (
    sleep 30
    if ! out=$("$HOME/bin/ai-eval" 2>&1); then
      notify-send -u critical "ai-eval: harness degraded" "$(echo "$out" | grep '^✗' | head -5)"
    fi
  ) &
fi
