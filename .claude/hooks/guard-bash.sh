#!/usr/bin/env bash
# PreToolUse guard: deny destructive Bash commands before they ever run.
# Claude pipes the pending tool call to us as JSON on stdin.
set -euo pipefail

cmd="$(jq -r '.tool_input.command // ""')"

if printf '%s' "$cmd" | grep -Eq 'rm[[:space:]]+-[a-z]*rf?|rm[[:space:]]+-[a-z]*fr?'; then
  # Exit 0 + this JSON = an authoritative "deny" decision.
  jq -n '{
    hookSpecificOutput: {
      hookEventName: "PreToolUse",
      permissionDecision: "deny",
      permissionDecisionReason: "Blocked by guard-bash hook: rm -rf is not allowed."
    }
  }'
  exit 0
fi

exit 0   # no output → normal permission flow continues
