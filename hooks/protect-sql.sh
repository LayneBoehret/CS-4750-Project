#!/usr/bin/env bash
# Shared PreToolUse hook (matcher: Write|Edit|Bash). Doesn't block outright —
# it makes Claude Code stop and ask for confirmation before an agent touches:
#   1. one of this project's hand-written SQL files (db/*.sql), or
#   2. app.py, which holds this project's database-connection and
#      query-execution code.
#
# Why: the course's AI policy requires both categories to be entirely the
# student's own work — see AGENTS.md. This hook is a backstop reminder, not
# a substitute for that rule: an "ask" that gets approved still means an
# agent wrote the code, which the policy forbids regardless of what this
# script decides. Default answer when this fires on app.py: no.
#
# Reads the hook's JSON payload on stdin and, when it looks like a write to
# a protected path, prints a PreToolUse "ask" decision as JSON.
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
    sys.exit(0)

tool_name = payload.get("tool_name", "")
tool_input = payload.get("tool_input", {}) or {}

SQL_PATH = re.compile(r"(^|[/\\\\])db[/\\\\][^/\\\\]+\.sql$", re.I)
APP_PATH = re.compile(r"(^|[/\\\\])app\.py$", re.I)

def classify(path):
    if not path:
        return None
    normalized = path.replace("\\\\", "/")
    if SQL_PATH.search(normalized):
        return "sql"
    if APP_PATH.search(normalized):
        return "app"
    return None

target = None
kind = None

if tool_name in ("Write", "Edit", "NotebookEdit"):
    target = tool_input.get("file_path", "")
    kind = classify(target)
elif tool_name == "Bash":
    command = tool_input.get("command", "") or ""
    # Only flag commands that look like they WRITE to a protected file --
    # redirection, in-place sed, tee, mv/cp onto one, or rm of one.
    # Plain reads (mysql ... < db/schema.sql, cat db/seed.sql, python app.py)
    # are left alone.
    write_pattern = re.compile(
        r"(>{1,2}\s*[^\s|&]*\b(db[/\\\\][^\s|&]+\.sql|app\.py)\b"
        r"|\bsed\s+-i[^\n]*\b(db[/\\\\][^\s|&]+\.sql|app\.py)\b"
        r"|\btee\b[^\n]*\b(db[/\\\\][^\s|&]+\.sql|app\.py)\b"
        r"|\b(mv|cp|rm)\b[^\n]*\b(db[/\\\\][^\s|&]+\.sql|app\.py)\b)",
        re.I,
    )
    m = write_pattern.search(command)
    if m:
        found = re.search(r"(db[/\\\\][^\s|&]+\.sql|app\.py)", m.group(0), re.I)
        target = found.group(0) if found else None
        kind = classify(target)

if kind == "sql":
    reason = (
        "This touches " + target + ", one of this project'"'"'s hand-written "
        "SQL files. Per the course AI policy and AGENTS.md, all SQL must be "
        "entirely the student'"'"'s own work -- no AI generation permitted. Is "
        "this edit actually needed, and does a person on the team know it is "
        "happening? If not, say no and write the SQL by hand instead."
    )
elif kind == "app":
    reason = (
        "This touches app.py, which holds this project'"'"'s database "
        "connection and query-execution code. Per the course AI policy and "
        "AGENTS.md, that code must be entirely the student'"'"'s own work -- no "
        "AI generation of it is permitted, even with approval here. Default "
        "answer: no. Write or edit this by hand instead of approving this "
        "tool call."
    )
else:
    reason = None

if reason:
    print(json.dumps({
        "hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": "ask",
            "permissionDecisionReason": reason,
        }
    }))
'
