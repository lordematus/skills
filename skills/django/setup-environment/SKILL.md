---
name: django-setup-environment
description: Set up a new Django development project with uv and the latest stable, supported Python version.
---

# Set Up a Django Development Environment

Use this skill when creating a new Django project environment with `uv`.

## Requirements

- Homebrew must be installed and available as `brew`.
- Python does not designate releases as “LTS.” Choose the newest stable CPython minor version that is still supported and compatible with the current stable Django release. Do not select a prerelease or development version.
- Check the current support information rather than relying on a version number in this skill:
  - [Python version status](https://devguide.python.org/versions/)
  - [Django Python compatibility](https://docs.djangoproject.com/en/stable/faq/install/)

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

3. Check the Python and Django support pages linked above. Pick the latest stable, actively supported CPython minor version that the current stable Django supports. If the newest Python release is not supported by Django yet, pick the newest compatible version instead.
4. Install that Python version with `uv`, then initialize the project from its parent directory. Replace `<python-version>` with the selected major.minor (for example, `3.15` only if it is still the newest supported compatible version):

   ```sh
   uv python install <python-version>
   uv init --python <python-version> <project-name>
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

   Confirm the Python version matches the selected version and that Django reports no system-check issues. Use `uv run` for project commands so they run in the project's managed environment.

## Expected result

The project should contain a `pyproject.toml`, `.python-version`, `uv.lock`, a `.venv/`, and Django's `manage.py` and `config/` project package. Keep the lockfile under version control; do not commit `.venv/`.
