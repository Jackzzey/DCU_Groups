import os
import django
import getpass

os.environ.setdefault("DJANGO_SETTINGS_MODULE", "django_project.settings")
django.setup()

from django_app.models import (
    User, StudyProfile, GroupRoleProfile, Availability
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
    
    StudyProfile.objects.filter(user__isnull=True).delete()
    GroupRoleProfile.objects.filter(user__isnull=True).delete()
    
    try:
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
            display_name=username,
            moodle_id=None,
            degree="",
            year=None,
            study_profile=study,
            group_role_profile=group_role,
            firebase_uid=f"admin_{username}"
        )
        
        print(f"Success: Superuser '{username}' created.")
        print(f"You can now log in with username: {username}")
        
    except Exception as e:
        print(f"Error creating superuser: {e}")
        import traceback
        traceback.print_exc()


if __name__ == "__main__":
    main()