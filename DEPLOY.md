# Deploying Cville Eats to Google App Engine

The Flask app runs on **App Engine standard (Python 3.13)** and connects to our
existing **Cloud SQL for MySQL** instance over the Cloud SQL unix socket.

| | |
|---|---|
| GCP project | `cs4750db-512318` |
| Cloud SQL instance | `cs4750-db` (MySQL 8.4, `us-east1`) |
| Instance connection name | `cs4750db-512318:us-east1:cs4750-db` |
| App Engine region | `us-east1` (same region as the database) |
| Live URL | https://cs4750db-512318.ue.r.appspot.com |

## How the app connects

`get_conn()` in `app.py` checks the `INSTANCE_CONNECTION_NAME` environment
variable:

- **Set (on App Engine):** connects through the unix socket
  `/cloudsql/<INSTANCE_CONNECTION_NAME>`, which App Engine provides.
- **Not set (local dev):** connects to `DB_HOST`:`DB_PORT` from `.env`, as before.

Credentials (`DB_USER`, `DB_PASS`, `DB_NAME`) and the Flask `SECRET_KEY` come
from environment variables. On App Engine they are set in `app.yaml`.

## Prerequisites

1. A Google account with Owner (or Editor) on project `cs4750db-512318`.
2. [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) installed.
   On Windows: `winget install Google.CloudSDK`, then open a new terminal.
3. Logged in: `gcloud auth login`
4. The Cloud SQL instance running, with the `cville_eats` database loaded and a
   MySQL user/password for the app.

## 1. Create `app.yaml` from the template

`app.yaml` holds real credentials, so it is **gitignored**. Only the template
`app.yaml.example` is committed.

```powershell
Copy-Item app.yaml.example app.yaml
```

Edit `app.yaml` and fill in:

| Variable | Value |
|---|---|
| `DB_USER` | MySQL user on `cs4750-db` (list: `gcloud sql users list --instance=cs4750-db`) |
| `DB_PASS` | That user's password. Wrap in single quotes if it contains `#`, `"` or `:` |
| `DB_NAME` | `cville_eats` |
| `INSTANCE_CONNECTION_NAME` | `cs4750db-512318:us-east1:cs4750-db` |
| `SECRET_KEY` | Random string: `python -c "import secrets; print(secrets.token_hex(32))"` |

## 2. One-time project setup

Run these once per project, from any folder:

```powershell
# Use our project for all following commands
gcloud config set project cs4750db-512318

# Turn on the App Engine and Cloud SQL Admin APIs
gcloud services enable appengine.googleapis.com sqladmin.googleapis.com

# Create the App Engine app in the same region as Cloud SQL (permanent; cannot be changed later)
gcloud app create --region=us-east1

# Let App Engine's service account connect to Cloud SQL
gcloud projects add-iam-policy-binding cs4750db-512318 `
  --member="serviceAccount:cs4750db-512318@appspot.gserviceaccount.com" `
  --role="roles/cloudsql.client"
```

## 3. Deploy

Run from the **project folder** (the one containing `app.yaml`):

```powershell
cd C:\path\to\CS-4750-Project
gcloud app deploy
```

From any other folder, point at the file instead:
`gcloud app deploy C:\path\to\CS-4750-Project\app.yaml`

`.gcloudignore` keeps the virtualenv, `.git`, `.env`, `data/`, `db/`,
`scripts/` and docs out of the upload. App Engine installs packages from
`requirements.txt` and starts the app with `gunicorn -b :$PORT app:app`.

## 4. Open the app

```powershell
gcloud app browse
```

or go to https://cs4750db-512318.ue.r.appspot.com

## 5. Logs and troubleshooting

```powershell
gcloud app logs tail -s default
```

| Error | Cause / fix |
|---|---|
| `Failed to create cloud build ... PERMISSION_DENIED ... serviceusage` | Deployed too soon after enabling APIs / creating the app. Wait ~5 minutes and deploy again. |
| `Can't connect to MySQL server on '127.0.0.1'` | `INSTANCE_CONNECTION_NAME` not set in `app.yaml` (or misspelled), so the local branch ran. |
| `Can't connect to MySQL server on '/cloudsql/...'` | Wrong connection name, or the service account lacks `roles/cloudsql.client`. |
| `Access denied for user '...'` | `DB_USER` / `DB_PASS` in `app.yaml` don't match the Cloud SQL user. |
| `ModuleNotFoundError` | Package missing from `requirements.txt`. |

## Running locally (unchanged)

See `README.md`. Locally `INSTANCE_CONNECTION_NAME` is not set, so the app uses
`DB_HOST`/`DB_PORT` from `.env`.
