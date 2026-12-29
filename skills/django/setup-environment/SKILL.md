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

1. Ask for or determine the project name and parent directory. Inspect the destination first; do not overwrite or initialize an existing project without the user's approval.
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

5. Add Django and generate the initial project configuration:

   ```sh
   uv add django
   uv run django-admin startproject config .
   ```

6. Verify the environment and generated project:

   ```sh
   uv run python --version
   uv run python manage.py check
   ```

   Confirm that the reported interpreter is Python 3 and that Django reports no system-check issues. Use `uv run` for project commands so they run in the project's managed environment. If Django dependency resolution rejects the newest Python, report the incompatibility and ask before choosing an older Python version.

## Expected result

The project should contain a `pyproject.toml`, `.python-version`, `uv.lock`, a `.venv/`, and Django's `manage.py` and `config/` project package. Keep the lockfile under version control; do not commit `.venv/`.
