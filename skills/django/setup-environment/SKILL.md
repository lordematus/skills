---
name: django-setup-environment
description: Set up a new Django development project with uv and its newest stable managed Python 3.
---

# Set Up a Django Development Environment

Use this skill when creating a new Django project environment with `uv`.

## Requirements

- Homebrew must be installed and available as `brew`.
- Python does not designate releases as “LTS.” Do not research or hard-code a minor version; request Python 3 from `uv` and let it install and select its newest stable managed release.

## Workflow

1. Ask for or determine the project name and parent directory. Choose a valid Python identifier for the name (letters, digits, and underscores; it must not start with a digit) so it can also be used as the Django project package name. Inspect the destination first; do not overwrite or initialize an existing project without the user's approval.
2. Update Homebrew metadata, then install or upgrade `uv`:

   ```sh
   brew update
   if brew list --versions uv >/dev/null 2>&1; then
     brew upgrade uv
   else
     brew install uv
   fi
   uv --version
   ```

3. Ask `uv` to install its newest stable managed Python 3 release:

   ```sh
   uv python install 3
   ```

4. Initialize the project from its parent directory. The `3` request and `--managed-python` tell `uv` to use its managed Python and select the newest matching stable release:

   ```sh
   uv init --python 3 --managed-python <project-name>
   cd <project-name>
   ```

5. Ensure the uv project's `.gitignore` excludes the local virtual environment and Django's default SQLite database. Preserve existing ignore rules and append only missing entries:

   ```sh
   touch .gitignore
   for pattern in '.venv/' 'db.sqlite3'; do
     grep -qxF "$pattern" .gitignore || printf '%s\n' "$pattern" >> .gitignore
   done
   ```

6. Add Django and generate the Django project in its own standard nested directory. Use the same project name passed to `uv init`; do not pass `.` as the destination, since that would place Django's files alongside the uv project and infrastructure files:

   ```sh
   uv add django
   uv run django-admin startproject <project-name>
   ```

7. Verify the environment, generated project, and ignore rules:

   ```sh
   uv run python --version
   uv run python <project-name>/manage.py check
   git check-ignore -v .venv/ <project-name>/db.sqlite3
   ```

   Confirm that the reported interpreter is Python 3, Django reports no system-check issues, and Git shows ignore rules for both paths. The SQLite database is created when migrations run, so keep its ignore rule even before the file exists. Use `uv run` for project commands so they run in the project's managed environment. If Django dependency resolution rejects the newest Python, report the incompatibility and ask before choosing an older Python version.

## Expected result

The uv project root should contain `pyproject.toml`, `.python-version`, `uv.lock`, and `.gitignore` rules for `.venv/` and `db.sqlite3`. Django's default layout should be nested under the project-name directory, with `manage.py` and the matching inner project package. Keep the lockfile under version control; never commit `.venv/` or the local SQLite database.
