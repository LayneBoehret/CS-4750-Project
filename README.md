# Cville Eats

Flask app over our MySQL database. Runs locally only. Doesn't touch the GCP database rn.

I added some hooks and rules for ai so it doesn't accidentally edit anything we're not supposed to without direct acceptance. This is for the sql and connecting the sql into the app mostly.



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

Pages: `/` top rated, `/restaurants` all of them, `/restaurants/<id>` detail.

## If it breaks

- **`flask` not recognized** - venv isn't active, prompt should say `(.venv)`.
  If activation is blocked: `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`
- **`mysql` not recognized** - add `C:\Program Files\MySQL\MySQL Server 8.0\bin` to PATH,
  then fully restart VS Code (a new terminal tab is not enough).
- **Database connection error** - MySQL isn't running: `net start MySQL80`
- **`net start`/`net stop` says access denied** - run that PowerShell as Administrator
- **Address already in use** - app already running, or use `--port 5001`
- **Password with `$` or a backtick** - fine for the app, but don't `source .env` in bash, it mangles it.

## Notes

All SQL is hand-written in `app.py`, copied from `db/queries.sql`. No ORM - don't add any cus the sql has to be ours (milestone 2).
