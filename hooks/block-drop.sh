#!/usr/bin/env bash
# Shared PreToolUse hook (matcher: Bash). Blocks destructive DROP statements
# against anything that isn't an obvious local/test database.
#
# Reads the hook's JSON payload on stdin, pulls tool_input.command out of it
# with Python (no jq dependency), and — if it looks unsafe — prints a
# PreToolUse "deny" decision as JSON, which Claude Code applies regardless
# of this script's exit code.
#
# IMPORTANT: the Python code is passed via -c, not `python - <<EOF`, so the
# original stdin (the hook's JSON payload) stays available to json.load()
# instead of being consumed by the heredoc itself.

input="$(cat)"

printf '%s' "$input" | python -c '
import json
import re
import sys

try:
    payload = json.load(sys.stdin)
except Exception:
    sys.exit(0)  # malformed input: do not block on our own parsing failure

command = payload.get("tool_input", {}).get("command", "") or ""

looks_like_drop = re.search(r"\bdrop\s+(database|table)\b", command, re.I)
looks_like_test_db = re.search(r"(_test\b|cville_eats_test)", command, re.I)

if looks_like_drop and not looks_like_test_db:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "deny",
            "permissionDecisionReason": (
                "Blocked: this DROP targets a database that does not look "
                "like a local test database (expected a name containing "
                "\"_test\" or \"cville_eats_test\"). Our shared GCP Cloud SQL "
                "instance holds the graded data -- never drop it by accident. "
                "If this really is a local test database, rename it to match, "
                "or run this command yourself outside Claude Code."
            ),
        }
    }))
'
