---
name: django-setup-docker-postgresql
description: Containerize a uv-managed Django project with Docker Compose, PostgreSQL, Alpine images, and source watching.
---

# Set Up Docker and PostgreSQL for Django

Use this skill to add a local Docker Compose development environment to a Django project managed by `uv`.

## Requirements and conventions

- Inspect the project before editing. Preserve existing Docker, Compose, settings, and environment configuration; ask before replacing conflicting setup.
- Require Docker Compose 2.22 or newer for Compose Watch.
- Use an Alpine-based Python image with `uv` already installed. Match its Python minor version to the project's `.python-version` or `requires-python`.
- Keep the Compose file named `compose.yml` at the repository root.
- Use the repository root as the build context when `pyproject.toml` and `uv.lock` are there.
- Never commit `.env`, real credentials, `.venv/`, or a local SQLite database. Use a named Docker volume for PostgreSQL data.

## Determine the project paths

Before writing Docker or Compose files, locate the `pyproject.toml`, `uv.lock`, `.python-version`, `manage.py`, settings package, and Django app directories. Do not assume they are all in the same directory.

- Set the **build context** to the directory containing `pyproject.toml` and `uv.lock` (usually the repository root). Place `Dockerfile` and `compose.yml` there so paths in their examples are relative to that context.
- Set the **Django working directory** to the directory containing `manage.py`, expressed relative to the build context. It may be `.` or a nested path such as `services/`.
- Set the **manage.py path** relative to the Django working directory (usually just `manage.py`).
- Set the **watch source path** to the source directory or directories containing the Django settings and app code, relative to the build context. Watch those paths, not a presumed `services/` directory.

Put the discovered relative paths in `.env.example` as `DJANGO_WORKDIR`, `DJANGO_MANAGE_PY`, and `DJANGO_SOURCE_PATH`; use `.` for `DJANGO_WORKDIR` when `manage.py` is at the build-context root. Use the same values in the Docker build, Compose working directory, command, and watch rules. If Django source is split across directories, add one watch rule per source directory.

## Workflow

1. Inspect the project's Python pin, `pyproject.toml`, lockfile, Django entry point, settings module, existing database configuration, and ignore files. Record the build context, Django working directory, manage.py path, and source paths as described above. If the project has no `uv.lock`, generate it with `uv lock` before using the Dockerfile below.
2. Add Psycopg through `uv` if the project does not already have a PostgreSQL driver:

   ```sh
   uv add 'psycopg[binary]'
   ```

   Let `uv` update `pyproject.toml` and `uv.lock`; do not edit the lockfile manually. Psycopg publishes musllinux wheels, but if the selected package/platform combination cannot resolve a wheel, follow Psycopg's installation guidance for the required Alpine build dependencies.
3. Configure Django to read its development secret and PostgreSQL connection settings from environment variables in the active settings module. Adapt existing settings rather than replacing unrelated configuration:

   ```python
   import os

   SECRET_KEY = os.environ["DJANGO_SECRET_KEY"]

   DATABASES = {
       "default": {
           "ENGINE": "django.db.backends.postgresql",
           "NAME": os.environ["POSTGRES_DB"],
           "USER": os.environ["POSTGRES_USER"],
           "PASSWORD": os.environ["POSTGRES_PASSWORD"],
           "HOST": os.environ.get("POSTGRES_HOST", "db"),
           "PORT": os.environ.get("POSTGRES_PORT", "5432"),
       }
   }
   ```

4. Create or update `.env.example` with local-development placeholders, and create `.env` from it without overwriting an existing file. For example:

   ```dotenv
   DJANGO_SECRET_KEY=local-development-only-change-this
   DJANGO_WORKDIR=.
   DJANGO_MANAGE_PY=manage.py
   DJANGO_SOURCE_PATH=.
   POSTGRES_DB=django_db
   POSTGRES_USER=django_user
   POSTGRES_PASSWORD=local-development-only-change-this
   ```

   Replace the path defaults with the paths discovered in the target project. Prefer a narrow Django source directory for `DJANGO_SOURCE_PATH`; if it must be `.`, add ignore entries for the dependency/build files to the sync rule so they are handled by their rebuild rules instead. Ensure `.env` and `.env.*` are ignored by Git while preserving an exception for `.env.example`. These values are for local development only, not production.
5. Add a root `.dockerignore` so local state and secrets are excluded from the build context:

   ```dockerignore
   .git/
   .venv/
   .env
   .env.*
   __pycache__/
   *.py[cod]
   db.sqlite3
   ```

6. Add a `Dockerfile` at the build-context root. Use the Alpine `uv` image matching the project's Python pin (for example, Python 3.13):

   ```dockerfile
   FROM ghcr.io/astral-sh/uv:python3.13-alpine

   ENV PYTHONDONTWRITEBYTECODE=1 \
       PYTHONUNBUFFERED=1 \
       UV_COMPILE_BYTECODE=1 \
       UV_LINK_MODE=copy

   WORKDIR /app

   # Install locked dependencies before copying frequently changing source.
   COPY pyproject.toml uv.lock .python-version ./
   RUN uv sync --frozen --no-install-project --no-editable

   # Copy the project source from the build context. Keep paths aligned with
   # the project's pyproject.toml and Django layout.
   COPY . .
   RUN uv sync --locked --no-editable

   ENV PATH="/app/.venv/bin:$PATH"

   # Set DJANGO_WORKDIR as a Compose build arg to the directory containing
   # manage.py, relative to the build context (use "." for the context root).
   ARG DJANGO_WORKDIR=.
   WORKDIR /app/${DJANGO_WORKDIR}
   CMD ["uv", "run", "python", "manage.py", "runserver", "0.0.0.0:8000"]
   ```

   `DJANGO_WORKDIR` is supplied as a Compose build arg below. The default `.` works when `manage.py` is in the build-context root; for a nested Django project, set it to that relative directory. `DJANGO_MANAGE_PY` may point to a different entry-point path relative to the working directory, and Compose overrides the default command accordingly. The dependency layer is copied before source to preserve build caching. If the project has no `.python-version`, choose a Python tag compatible with `requires-python`, omit `.python-version` from this `COPY`, and omit its Compose Watch rule. If the application is installed as a non-editable package, ensure the watch rules update the source location Python imports.
7. Add `compose.yml` at the build-context root with a Django `web` service and a PostgreSQL `db` service. Use a supported, explicit PostgreSQL major with its Alpine tag. PostgreSQL 19 is the current supported major in this environment; its persistent data mount is `/var/lib/postgresql` (PostgreSQL 17 and earlier use `/var/lib/postgresql/data`, so match the chosen image's documentation).

   ```yaml
   services:
     web:
       build:
         context: .
         args:
           DJANGO_WORKDIR: ${DJANGO_WORKDIR:-.}
       working_dir: /app/${DJANGO_WORKDIR:-.}
       command: ["uv", "run", "python", "${DJANGO_MANAGE_PY:-manage.py}", "runserver", "0.0.0.0:8000"]
       ports:
         - "127.0.0.1:8000:8000"
       environment:
         DJANGO_SECRET_KEY: ${DJANGO_SECRET_KEY:?Set DJANGO_SECRET_KEY in .env}
         POSTGRES_DB: ${POSTGRES_DB:?Set POSTGRES_DB in .env}
         POSTGRES_USER: ${POSTGRES_USER:?Set POSTGRES_USER in .env}
         POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env}
         POSTGRES_HOST: db
         POSTGRES_PORT: "5432"
         DJANGO_MANAGE_PY: ${DJANGO_MANAGE_PY:-manage.py}
       depends_on:
         db:
           condition: service_healthy
       develop:
         watch:
           - action: sync
             path: ${DJANGO_SOURCE_PATH:?Set DJANGO_SOURCE_PATH in .env}
             target: /app/${DJANGO_SOURCE_PATH:?Set DJANGO_SOURCE_PATH in .env}
             ignore:
               - __pycache__/
               - pyproject.toml
               - uv.lock
               - .python-version
               - Dockerfile
               - compose.yml
           - action: rebuild
             path: ./pyproject.toml
           - action: rebuild
             path: ./uv.lock
           - action: rebuild
             path: .python-version
           - action: rebuild
             path: Dockerfile

     db:
       image: postgres:19-alpine
       environment:
         POSTGRES_DB: ${POSTGRES_DB:?Set POSTGRES_DB in .env}
         POSTGRES_USER: ${POSTGRES_USER:?Set POSTGRES_USER in .env}
         POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env}
       volumes:
         - postgres_data:/var/lib/postgresql
       healthcheck:
         test: ["CMD-SHELL", "pg_isready -U \"$${POSTGRES_USER}\" -d \"$${POSTGRES_DB}\""]
         interval: 5s
         timeout: 5s
         retries: 5

   volumes:
     postgres_data:
   ```

   Set `DJANGO_WORKDIR`, `DJANGO_MANAGE_PY`, and `DJANGO_SOURCE_PATH` in `.env` from the discovered paths. The working directory and source target then match the project layout without assuming a directory name. If source lives in multiple directories, add a sync rule for each and preserve the relative structure at its container target. Keep PostgreSQL off published host ports unless the user needs host-side database access.
8. Start the development services with Compose Watch:

   ```sh
   docker compose up --build --watch
   ```

   Compose Watch syncs changes under the configured Django source path(s) into the running web container and rebuilds when `pyproject.toml`, `uv.lock`, `.python-version`, or `Dockerfile` changes. Do not bind-mount the host `.venv/` over the container environment.
9. Run migrations and verify Django inside the container:

   ```sh
   docker compose exec web sh -c 'uv run python "$DJANGO_MANAGE_PY" migrate'
   docker compose exec web sh -c 'uv run python "$DJANGO_MANAGE_PY" check'
   ```

   Run these commands from the directory containing `compose.yml`, with the same `.env` values used by Compose. Open `http://127.0.0.1:8000/` to verify the app. Stop containers with `docker compose down`; do not add `-v` unless the user explicitly wants to delete the persistent database volume.

## References

- [LearnDjango: Django, Docker, and PostgreSQL](https://learndjango.com/tutorials/django-docker-and-postgresql-tutorial)
- [uv: Using uv in Docker](https://docs.astral.sh/uv/guides/integration/docker/)
- [Docker Compose Watch](https://docs.docker.com/compose/how-tos/file-watch/)
- [PostgreSQL supported versions](https://www.postgresql.org/support/versioning/)
- [lordematus/services project layout](https://github.com/lordematus/services/tree/main)
