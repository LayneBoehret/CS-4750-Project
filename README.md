# Cville Eats

Flask app over our MySQL database. to run locally see below, otherwise https://cs4750db-512318.ue.r.appspot.com/home is the link to the gcp hosted app.
AI-agent rules (course AI policy, protected SQL/DB files, hooks) live in `AGENTS.md`. Deployment notes are in `docs/DEPLOY.md`.


## Need installed

- Python 3
- MySQL Community Server 8.0 (Windows: "MySQL Installer", pick **Server only**)

Flask renders the pages, so there is no separate front end to start. One command runs everything.

## Setup (once)

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
```

Copy `.env.example` to `.env` and put your MySQL root password in `DB_PASS=`.
`.env` is gitignored - do not commit it.

Load the database (deletes and rebuilds the local `cville_eats`):

```powershell
mysql -u root -p -e "DROP DATABASE IF EXISTS cville_eats; CREATE DATABASE cville_eats CHARACTER SET utf8mb4;"
mysql -u root -p cville_eats < db/schema.sql
mysql -u root -p cville_eats < db/seed.sql
mysql -u root -p cville_eats < db/advanced.sql
```

## Run

MySQL is a background service, not auto-start on this machine - turn it on before running the app, off when done:

```powershell
net start MySQL80
net stop MySQL80
```

```powershell
.\.venv\Scripts\Activate.ps1
flask --app app run --debug
```

Open http://127.0.0.1:5000 . Ctrl+C to stop.

## Notes

All SQL is hand-written in `app.py`, copied from `db/queries.sql`. No ORM - don't add any cus the sql has to be ours (milestone 2).
