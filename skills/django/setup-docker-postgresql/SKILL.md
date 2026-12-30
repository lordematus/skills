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

## Reference project layout

For the `lordematus/services` layout, the repository root contains `pyproject.toml`, `uv.lock`, `.python-version`, and the `services/` directory. Django's `manage.py`, `core/` app, and inner `services/` settings package live under that directory:

```text
repository/
├── .python-version
├── pyproject.toml
├── uv.lock
├── Dockerfile
├── compose.yml
└── services/
    ├── manage.py
    ├── core/
    └── services/
        └── settings.py
```

Use the actual project paths if the Django source tree differs. In this example, build from the repository root and copy/watch `services/`.

## Workflow

1. Inspect the project's Python pin, `pyproject.toml`, lockfile, Django entry point, settings module, existing database configuration, and ignore files. For the reference layout, the Python pin is `3.13` and Django settings are in `services/services/settings.py`. If the project has no `uv.lock`, generate it with `uv lock` before using the Dockerfile below.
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
   POSTGRES_DB=services
   POSTGRES_USER=services
   POSTGRES_PASSWORD=local-development-only-change-this
   ```

   Ensure `.env` and `.env.*` are ignored by Git while preserving an exception for `.env.example`. These values are for local development only, not production.
5. Add a root `.dockerignore` so local state and secrets are excluded from the build context:

   ```dockerignore
   .git/
   .opencode/skills/
   .venv/
   .env
   .env.*
   __pycache__/
   *.py[cod]
   db.sqlite3
   ```

6. Add a root `Dockerfile`. Use the Alpine `uv` image matching the project's Python pin (the reference project's `.python-version` is `3.13`):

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

   # Reference services layout: Django source is under services/.
   COPY services/ ./services/
   RUN uv sync --locked --no-editable

   ENV PATH="/app/.venv/bin:$PATH"

   CMD ["uv", "run", "python", "services/manage.py", "runserver", "0.0.0.0:8000"]
   ```

   The separate dependency and source layers follow uv's Docker guidance. If the project has no `.python-version`, choose a Python tag compatible with its `requires-python`, omit `.python-version` from this `COPY`, and omit its Compose Watch rule. If its application is installed as a non-editable package, make sure Compose Watch updates what Python actually imports; the reference layout has `package = false`, so syncing `services/` updates the source used by Django.
7. Add root `compose.yml` with a Django `web` service and a PostgreSQL `db` service. Use a supported, explicit PostgreSQL major with its Alpine tag. PostgreSQL 19 is the current supported major in this environment; its persistent data mount is `/var/lib/postgresql` (PostgreSQL 17 and earlier use `/var/lib/postgresql/data`, so match the chosen image's documentation).

   ```yaml
   services:
     web:
       build:
         context: .
       command: uv run python services/manage.py runserver 0.0.0.0:8000
       ports:
         - "127.0.0.1:8000:8000"
       environment:
         DJANGO_SECRET_KEY: ${DJANGO_SECRET_KEY:?Set DJANGO_SECRET_KEY in .env}
         POSTGRES_DB: ${POSTGRES_DB:?Set POSTGRES_DB in .env}
         POSTGRES_USER: ${POSTGRES_USER:?Set POSTGRES_USER in .env}
         POSTGRES_PASSWORD: ${POSTGRES_PASSWORD:?Set POSTGRES_PASSWORD in .env}
         POSTGRES_HOST: db
         POSTGRES_PORT: "5432"
       depends_on:
         db:
           condition: service_healthy
       develop:
         watch:
           - action: sync
             path: ./services
             target: /app/services
             ignore:
               - __pycache__/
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

   Keep PostgreSQL off published host ports unless the user needs host-side database access. If `compose.yml` is in a subdirectory instead of the repository root, adjust build context and watch paths.
8. Start the development services with Compose Watch:

   ```sh
   docker compose up --build --watch
   ```

   Compose Watch syncs changes under `services/` into the running web container and rebuilds when `pyproject.toml`, `uv.lock`, `.python-version`, or `Dockerfile` changes. Do not bind-mount the host `.venv/` over the container environment.
9. Run migrations and verify Django inside the container:

   ```sh
   docker compose exec web uv run python services/manage.py migrate
   docker compose exec web uv run python services/manage.py check
   ```

   Open `http://127.0.0.1:8000/` to verify the app. Stop containers with `docker compose down`; do not add `-v` unless the user explicitly wants to delete the persistent database volume.

## References

- [LearnDjango: Django, Docker, and PostgreSQL](https://learndjango.com/tutorials/django-docker-and-postgresql-tutorial)
- [uv: Using uv in Docker](https://docs.astral.sh/uv/guides/integration/docker/)
- [Docker Compose Watch](https://docs.docker.com/compose/how-tos/file-watch/)
- [PostgreSQL supported versions](https://www.postgresql.org/support/versioning/)
- [lordematus/services project layout](https://github.com/lordematus/services/tree/main)
