import os
import django
import getpass

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "django_project.settings")
django.setup()

from django_app.models import (
    User,
    AcademicProfile,
    StudyProfile,
    GroupRoleProfile,
    Availability,
)


def main():
    print("=== Create Django Superuser with Required Profiles ===")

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

    try:
        academic = AcademicProfile.objects.create(year=1, degree="General Science")

        # Availability (required for StudyProfile)
        avail = Availability.objects.create()

        study = StudyProfile.objects.create(
            style="mixed", focus=0.5, collaboration=0.5, urgency=0.5, availability=avail
        )

        group_role = GroupRoleProfile.objects.create()

        User.objects.create_superuser(
            username=username,
            email=email,
            password=password,
            academic_profile=academic,
            study_profile=study,
            group_role_profile=group_role,
        )

        print(f"Superuser '{username}' and required profiles created successfully.")

    except Exception as e:
        print(f"An error occurred: {e}")


if __name__ == "__main__":
    main()
