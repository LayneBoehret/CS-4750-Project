# AI Usage Log

Tool: Claude Code (Anthropic), model Claude Opus 5.5.
Per the course AI policy, the AI did **not** write, edit, or run any SQL, and did
not write or edit any code that connects to or queries the database
(`get_conn`, `query*` helpers, route bodies in `app.py`, `db/*.sql`,
`scripts/generate_seed.py`). All of that is my own work.

---

## 2026-12-06 — UI redesign of templates (presentation only)

**What:** Restyled every page with one shared design and replaced the green
Bootstrap theme with a terracotta accent. Left `{# TODO / NOTE #}` comments in
templates where `app.py` or SQL changes are needed; I make those changes myself.

**Files created:** `static/css/style.css`, `templates/_macros.html`
**Files changed:** `templates/base.html`, `index.html`, `login.html`,
`register.html`, `restaurants.html`, `detail.html`, `profile.html`

**How to check:** `git diff -- templates/ static/`; run the app and look at each
page. No template runs a query — they only display variables the routes pass in.

---

## 2026-12-06 — App Engine deployment setup

### Step 1: project survey (read only)
**What:** Identified entry file (`app.py`, object `app`), driver (PyMySQL),
imported packages, and which files contain database code.
**Files:** none changed.

### Step 2: requirements.txt
**What:** Added missing `bcrypt` (app would crash without it), `gunicorn`
(App Engine web server), and `cryptography` (PyMySQL needs it for MySQL 8
password auth over TCP). Pinned versions to what is in my local `.venv`.
Left out `pandas` on purpose — only `scripts/` uses it.
**Files changed:** `requirements.txt`
**How to check:** `git diff requirements.txt`; `pip install -r requirements.txt`
in a fresh venv.

### Step 3–4: App Engine config
**What:** Created App Engine standard config (`python313`,
`gunicorn -b :$PORT app:app`) with env-var placeholders, a committed template
with fake values, gitignored the real one, and added `.gcloudignore` so the
venv, git history, `.env`, data, SQL files, scripts and AI config aren't uploaded.
**Files created:** `app.yaml` (gitignored), `app.yaml.example`, `.gcloudignore`
**Files changed:** `.gitignore` (added `app.yaml`)
**How to check:** `git check-ignore -v app.yaml` prints the `.gitignore` rule;
`git status` shows `app.yaml.example` but not `app.yaml`.

### Secret key (one line in app.py, approved by me)
**What:** Changed `app.secret_key = "secret"` to read `SECRET_KEY` from the
environment, falling back to `"secret"` for local dev. This is Flask session
config, not database code; I approved this specific edit.
**Files changed:** `app.py` line 16 only.
**How to check:** `git diff app.py` — exactly one line differs.

### Installed Google Cloud CLI (local machine only)
**What:** Installed Google Cloud SDK 594.0.1 with `winget install Google.CloudSDK`
(I approved). No cloud resources were created or changed.
**Files:** none in the repo.
**How to check:** `gcloud --version` in a new terminal.

### Looked up GCP project and Cloud SQL instance (read-only gcloud)
**What:** Ran read-only `gcloud projects list`, `gcloud sql instances list`,
`gcloud app describe`, `gcloud services list`. Found project `cs4750db-512318`,
instance `cs4750-db` in `us-east1` (MySQL 8.4), no App Engine app yet,
sqladmin API already enabled. Filled `INSTANCE_CONNECTION_NAME` in `app.yaml`.
**Files changed:** `app.yaml` (gitignored).
**How to check:** `gcloud sql instances list --project=cs4750db-512318`.

### Diagnosed first `gcloud app deploy` failure (read-only)
**What:** Read the local gcloud log and project IAM policy. The deploy uploaded
14 files, then Cloud Build refused to start: `PERMISSION_DENIED ... Grant the
caller the roles/serviceusage.serviceUsageConsumer role ... Propagation of the
new permission may take a few minutes.` The required roles were already in
place (my account is Owner, the App Engine service account is Editor), so the
cause was running deploy right after enabling APIs / creating the app, before
permissions propagated. Fix: wait a few minutes and re-run deploy. No code or
cloud changes made.
**How to check:** `%APPDATA%\gcloud\logs\2026.12.06\11.46.14.068483.log`;
`gcloud projects get-iam-policy cs4750db-512318`.

### Tutoring on Cloud SQL unix-socket connection (I wrote the code)
**What:** I asked the AI to write `get_conn`; it declined per the course policy.
Instead it explained, step by step, what had to change (read
`INSTANCE_CONNECTION_NAME`, branch on it, use PyMySQL's `unix_socket` argument
with `/cloudsql/<name>` on App Engine, keep host/port locally) and reviewed the
code I wrote. The AI did not write or edit `get_conn`.
**Files changed by AI:** none.
**How to check:** `git diff app.py` / `git log -p app.py` — the `get_conn`
change is in my own commit.

### Deployment instructions (step 8)
**What:** Wrote `DEPLOY.md`: prerequisites, filling `app.yaml` from
`app.yaml.example`, the one-time gcloud setup commands, deploy/browse/logs
commands, and a troubleshooting table based on errors hit during this deploy.
**Files created:** `DEPLOY.md`
**How to check:** follow it on a clean checkout; commands match
`gcloud --help` for each subcommand.

### Verified live deployment (read-only)
**What:** After I deployed version `20261206t130828`, the AI checked it with
read-only `gcloud app versions list`, HTTP GETs of `/`, `/home`,
`/restaurants`, `/register` and the stylesheet (all 200; `/restaurants` lists
192 restaurants from Cloud SQL), and `gcloud logging read` (no errors in the
last hour). No changes made.
**How to check:** open https://cs4750db-512318.ue.r.appspot.com ;
`gcloud app versions list`.
