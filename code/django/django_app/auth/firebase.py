from firebase_admin import auth as firebase_auth
from rest_framework import authentication, exceptions
from yourapp.models import User

class FirebaseAuthentication(authentication.BaseAuthentication):
  def authenticate(self, request):
    header = request.headers.get("Authorization")
    if not header:
      return None
    try:
      token = header.split(" ")[1]
      decoded = firebase_auth.verify_id_token(token)
    except Exception:
      raise exceptions.AuthenticationFailed("Invalid Firebase token")

    firebase_uid = decoded["uid"]

    user, _ = User.objects.get_or_create(
      firebase_uid=firebase_uid,
      defaults={
        "display_name": decoded.get("name", ""),
        "age": 0,
      },
    )

    return (user, None)
