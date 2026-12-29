---
name: django-setup-custom-user-model
description: Configure a Django project to use an AbstractUser subclass in the core app with a UUID primary key.
---

# Set Up a Custom Django User Model

Use this skill to configure a Django project to use a custom user model in its `core` app while retaining Django's standard `AbstractUser` behavior.

## Important considerations

- Configure the custom user model before the project's first database migration whenever possible. Changing `AUTH_USER_MODEL` after migrations and user-related tables exist can require complex manual data migrations.
- Django expects the swappable user model in the first migration of its app. If an existing `core` app has migrations that do not create `User` in `0001_initial.py`, stop and ask before editing or restructuring migrations.
- A UUID primary key makes identifiers less predictable, but it does not replace authorization or permission checks and does not by itself protect a superuser account.
- Follow the [LearnDjango custom user model tutorial](https://learndjango.com/tutorials/django-custom-user-model) for the `AbstractUser` approach, adapted here to use a `core` app and a UUID primary key.
- Follow Django's [custom user model documentation](https://docs.djangoproject.com/en/stable/topics/auth/customizing/#substituting-a-custom-user-model) for migration and model-reference requirements.

## Workflow

1. Inspect the Django project, settings, migrations, and database state. Check whether a `core` app and `core/models.py` already exist.
   - If the app does not exist, create it with `uv run python manage.py startapp core`.
   - If it exists, reuse it. Do not create a duplicate app.
   - If `core.models` already defines a `User` model, or `AUTH_USER_MODEL` points to a different custom model, stop and ask before replacing or changing it.
2. Ensure `"core"` is in `INSTALLED_APPS` in the active settings module.
3. If the local development server is running, stop it with Ctrl+C before editing the app code. In `core/models.py`, define the custom user using `AbstractUser` and override its primary key with a UUID. Keep Django's built-in user fields and behavior; do not replace `AbstractUser` with `AbstractBaseUser` for this setup:

   ```python
   import uuid

   from django.contrib.auth.models import AbstractUser
   from django.db import models


   class User(AbstractUser):
       id = models.UUIDField(
           primary_key=True,
           default=uuid.uuid4,
           editable=False,
       )
   ```

4. In the active settings module, set:

   ```python
   AUTH_USER_MODEL = "core.User"
   ```

   Do this before creating or applying the project's initial migrations. If the project has already migrated the default user model, do not attempt an automatic switch; explain the migration risk and ask how the user wants to proceed.
5. Update or create user references in project models and code appropriately:
   - Use `settings.AUTH_USER_MODEL` for model relationship declarations such as `ForeignKey` and `ManyToManyField`.
   - Use `django.contrib.auth.get_user_model()` when retrieving the model at runtime.
   - Avoid importing Django's built-in `User` directly.
6. Add the user creation and change forms in `core/forms.py`, adapted to the `User` model:

   ```python
   from django.contrib.auth.forms import AdminUserCreationForm, UserChangeForm

   from .models import User


   class CustomUserCreationForm(AdminUserCreationForm):
       class Meta:
           model = User
           fields = ("username", "email")


   class CustomUserChangeForm(UserChangeForm):
       class Meta:
           model = User
           fields = ("username", "email")
   ```

7. Update `core/admin.py` so Django admin uses the custom forms and model. If the model is not already registered, register it with a `UserAdmin` subclass:

   ```python
   from django.contrib import admin
   from django.contrib.auth.admin import UserAdmin

   from .forms import CustomUserCreationForm, CustomUserChangeForm
   from .models import User


   class CustomUserAdmin(UserAdmin):
       add_form = CustomUserCreationForm
       form = CustomUserChangeForm
       model = User
       list_display = [
           "email",
           "username",
           "is_staff",
           "is_active",
       ]


   admin.site.register(User, CustomUserAdmin)
   ```

   Inspect `core/admin.py` first and avoid duplicate registrations or overwriting existing custom admin behavior without the user's approval.
8. Create and apply the core app migration, then verify the project:

   ```sh
   uv run python manage.py makemigrations core
   uv run python manage.py migrate
   uv run python manage.py check
   ```

   Confirm the migration creates `core.User` with a UUID primary key and that Django's system checks pass. Run the relevant project tests if available.

## Expected result

The project uses `core.User` as its configured user model. It retains `AbstractUser`'s standard authentication fields and behavior while using UUID values for primary keys. Django admin uses custom creation and change forms for this model.
