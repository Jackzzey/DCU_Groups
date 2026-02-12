import os
import django
import getpass

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "django_project.settings")
django.setup()

from django_app.models import User


def main():
    print("=== Create Django Superuser ===")

    username = input("Enter username: ").strip()
    email = input("Enter email: ").strip()

    password = getpass.getpass("Enter password: ")
    password_confirm = getpass.getpass("Confirm password: ")

    if password != password_confirm:
        print("Error: Passwords do not match!")
        return

    if User.objects.filter(username=username).exists():
        print(f"Error: User '{username}' already exists!")
        return

    User.objects.create_superuser(username=username, email=email, password=password)
    print(f"Superuser '{username}' created successfully.")


if __name__ == "__main__":
    main()
