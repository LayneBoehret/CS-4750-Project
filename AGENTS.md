# Shared agent rules

These rules apply to every AI coding agent working in this repo (Claude Code,
Gemini CLI, Codex, or anything else) — see each tool's own config file for
where it picks this up.

## Course AI policy — read this first

Per the course syllabus, two categories of code in this project must be
**entirely the student's own work**. No AI agent may write, generate, or edit
them — this is not a style preference, it's an academic integrity rule:

1. **All SQL** — schema, seed data, application queries (INSERT/UPDATE/
   DELETE/SELECT), the advanced SQL (triggers/procedures/CHECKs), and any
   database-level security (GRANT/REVOKE, views, logs). Currently
   `db/schema.sql`, `db/seed.sql`, `db/queries.sql`, `db/advanced.sql`.
2. **All application-level code that establishes the DB connection or
   interacts with the database.** Currently this is `app.py`'s connection
   setup (`get_conn`) and query-execution helpers (`query`, `query_one`), and
   the body of every route that calls them.

An agent (any of them, this session included) must not write or edit files
or code in either category — not even with the person's approval of a single
edit, since the point is authorship, not whether one change looks safe. If
asked to add a feature that needs new SQL or a new DB-calling route, say so
and let the person write that part; help only with what's outside these two
categories: templates (presentation only, no DB calls), Flask routing
scaffolding that doesn't touch the database, hooks, deployment config,
docs, and reviewing/explaining code the person wrote.

`.claude/settings.json` wires up `.claude/hooks/guard.py`, which asks for
confirmation before an Edit/Write/Bash-redirect touches `db/*.sql` or
`app.py`. Treat an "ask" on `app.py` as a near-automatic no — the hook is a
backstop reminder, not a device for getting around the rule above.

## SQL

- Do not add an ORM, query builder, or auto-migration tool (SQLAlchemy,
  Alembic, Peewee, etc.) regardless of who is writing the SQL.
- `db/milestone2_submission.sql` is a generated concatenation of the four
  files above — don't hand-edit it.
- Never run `DROP DATABASE` / `DROP TABLE` against anything but a local test
  database. Never point scripts or commands at the shared GCP Cloud SQL
  instance unless the user explicitly asks for that.
- The same `guard.py` hook blocks an unsafe `DROP` via Bash; it does not cover
  dropping through a GUI client.

## Local dev

- See `README.md` for setup/run commands before changing them.
- Database access goes through PyMySQL only; parameters are always bound
  (`%s`), never interpolated into the SQL string — but per the policy above,
  this is the person's code to write, not an agent's.
