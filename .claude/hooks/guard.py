#!/usr/bin/env python3
"""Claude Code PreToolUse guard (replaces hooks/block-drop.sh + protect-sql.sh).

Reads the hook JSON payload on stdin and may print a PreToolUse decision:

  deny -- a Bash command that DROPs a database/table which doesn't look like
          a local test database (the shared GCP Cloud SQL instance holds the
          graded data).
  ask  -- an Edit/Write/NotebookEdit/Bash-redirect touching db/*.sql or
          app.py. The course AI policy (see AGENTS.md) says that code must be
          entirely the student's own work; this is a backstop reminder, not a
          way to get approval. Default answer: no.

Printing nothing means "no opinion". Malformed input never blocks.
"""
import json
import re
import sys

PROTECTED = r"(?:db[/\\][^\s|&]+\.sql|app\.py)"
SQL_PATH = re.compile(r"(^|/)db/[^/]+\.sql$", re.I)
APP_PATH = re.compile(r"(^|/)app\.py$", re.I)

# A Bash command "writes" a protected file via redirection, sed -i, tee, mv/cp/rm.
BASH_WRITE = re.compile(
    rf">{{1,2}}\s*[^\s|&]*{PROTECTED}"
    rf"|\bsed\s+-i[^\n]*{PROTECTED}"
    rf"|\btee\b[^\n]*{PROTECTED}"
    rf"|\b(?:mv|cp|rm)\b[^\n]*{PROTECTED}",
    re.I,
)
DROP = re.compile(r"\bdrop\s+(database|table)\b", re.I)
TEST_DB = re.compile(r"(_test\b|cville_eats_test)", re.I)

DENY_DROP = (
    "Blocked: this DROP targets a database that does not look like a local "
    'test database (expected a name containing "_test" or "cville_eats_test"). '
    "Our shared GCP Cloud SQL instance holds the graded data -- never drop it "
    "by accident. If this really is a local test database, rename it to "
    "match, or run this command yourself outside Claude Code."
)
ASK_SQL = (
    "This touches {t}, one of this project's hand-written SQL files. Per the "
    "course AI policy and AGENTS.md, all SQL must be entirely the student's "
    "own work -- no AI generation permitted. Is this edit actually needed, "
    "and does a person on the team know it is happening? If not, say no and "
    "write the SQL by hand instead."
)
ASK_APP = (
    "This touches app.py, which holds this project's database connection and "
    "query-execution code. Per the course AI policy and AGENTS.md, that code "
    "must be entirely the student's own work -- no AI generation of it is "
    "permitted, even with approval here. Default answer: no. Write or edit "
    "this by hand instead of approving this tool call."
)


def classify(path):
    path = (path or "").replace("\\", "/")
    if SQL_PATH.search(path):
        return "sql"
    if APP_PATH.search(path):
        return "app"
    return None


def decide(payload):
    tool = payload.get("tool_name", "")
    tin = payload.get("tool_input") or {}

    if tool == "Bash":
        cmd = tin.get("command") or ""
        if DROP.search(cmd) and not TEST_DB.search(cmd):
            return "deny", DENY_DROP
        m = BASH_WRITE.search(cmd)
        if m:
            found = re.search(PROTECTED, m.group(0), re.I)
            target = found.group(0) if found else ""
            kind = classify(target.replace("\\", "/"))
            if kind:
                return "ask", (ASK_SQL.format(t=target) if kind == "sql" else ASK_APP)
    elif tool in ("Write", "Edit", "NotebookEdit"):
        target = tin.get("file_path", "")
        kind = classify(target)
        if kind:
            return "ask", (ASK_SQL.format(t=target) if kind == "sql" else ASK_APP)
    return None


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return
    result = decide(payload)
    if result:
        decision, reason = result
        print(json.dumps({"hookSpecificOutput": {
            "hookEventName": "PreToolUse",
            "permissionDecision": decision,
            "permissionDecisionReason": reason,
        }}))


if __name__ == "__main__":
    main()
