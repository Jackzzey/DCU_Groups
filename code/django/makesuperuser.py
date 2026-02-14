import os
import django
import getpass

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "django_project.settings")
django.setup()

from django_app.models import (
    User, AcademicProfile, StudyProfile, GroupRoleProfile, Availability
)

def main():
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

    AcademicProfile.objects.filter(user__isnull=True).delete()
    StudyProfile.objects.filter(user__isnull=True).delete()
    GroupRoleProfile.objects.filter(user__isnull=True).delete()

    try:
        academic = AcademicProfile.objects.create(
            year=1, 
            degree="Computer Science",
            moodle_id=101
        )
        
        avail = Availability.objects.create()
        
        study = StudyProfile.objects.create(
            style="mixed",
            focus=5.0,
            collaboration=5.0,
            urgency=5.0,
            availability=avail
        )
        
        group_role = GroupRoleProfile.objects.create(
            leadership=5.0,
            collaboration=5.0,
            creativity=5.0,
            reliability=5.0
        )

        User.objects.create_superuser(
            username=username,
            email=email,
            password=password,
            academic_profile=academic,
            study_profile=study,
            group_role_profile=group_role,
            firebase_uid=f"admin_{username}"
        )
        
        print(f"Success: {username} created.")

    except Exception as e:
        print(f"Error: {e}")

if __name__ == "__main__":
    main()