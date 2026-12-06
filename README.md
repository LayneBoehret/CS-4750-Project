# Cville Eats

A Flask + MySQL app for finding and reviewing Charlottesville restaurants.

**Live app:** https://cs4750db-512318.ue.r.appspot.com

## Run locally

Needs Python 3 and MySQL 8.

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Copy `.env.example` to `.env` and set `DB_PASS`. Then load the database:

```powershell
mysql -u root -p -e "CREATE DATABASE cville_eats CHARACTER SET utf8mb4;"
mysql -u root -p cville_eats < db/schema.sql
mysql -u root -p cville_eats < db/seed.sql
mysql -u root -p cville_eats < db/advanced.sql
```

Run it:

```powershell
flask --app app run --debug
```

Open http://127.0.0.1:5000

## Deploy to GCP

See [docs/DEPLOY.md](docs/DEPLOY.md).

## Files

| Path | What |
|---|---|
| `app.py` | Flask routes and all SQL queries |
| `templates/`, `static/` | Pages and styles |
| `db/schema.sql` | Tables |
| `db/seed.sql` | Sample data |
| `db/advanced.sql` | Triggers and stored procedures |
| `db/security.sql` | Database users and privileges (run on Cloud SQL) |
