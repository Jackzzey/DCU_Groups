import firebase_admin
from firebase_admin import auth, credentials
from rest_framework import authentication, exceptions
from django.conf import settings
from django_app.models import User

# Initialize Firebase app only once
try:
    default_app = firebase_admin.get_app()
except ValueError:
    cred = credentials.Certificate("path/to/serviceAccountKey.json")
    default_app = firebase_admin.initialize_app(cred)


class FirebaseAuthentication(authentication.BaseAuthentication):
    """
    Authenticate with Firebase ID token.
    Auto-creates Django user on first login.
    """

    def authenticate(self, request):
        auth_header = request.headers.get("Authorization")

        if not auth_header:
            return None

        parts = auth_header.split()

        if len(parts) != 2 or parts[0].lower() != "bearer":
            raise exceptions.AuthenticationFailed("Invalid Authorization header")

        id_token = parts[1]

        try:
            decoded_token = auth.verify_id_token(id_token)
        except Exception:
            raise exceptions.AuthenticationFailed("Invalid Firebase token")

        uid = decoded_token.get("uid")
        email = decoded_token.get("email")
        name = decoded_token.get("name", "")

        if not uid:
            raise exceptions.AuthenticationFailed("Firebase token missing UID")

        # Try to find existing user, else create
        user, created = User.objects.get_or_create(
            firebase_uid=uid,
            defaults={
                "display_name": name,
                "email": email,
            },
        )

        return (user, None)
