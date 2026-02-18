<<<<<<< HEAD
import logging
from rest_framework import authentication, exceptions
from firebase_admin import auth as firebase_auth
from django_app.models import User
from urllib.parse import parse_qs
from channels.db import database_sync_to_async
from django.contrib.auth.models import AnonymousUser


logger = logging.getLogger(__name__)

class FirebaseAuthentication(authentication.BaseAuthentication):
    def authenticate(self, request):
        auth_header = request.headers.get("Authorization")
        if not auth_header:
            return None

        parts = auth_header.split()
        if len(parts) != 2 or parts[0].lower() != "bearer":
            raise exceptions.AuthenticationFailed("Invalid Authorization header format")

        id_token = parts[1]
        try:
            decoded_token = firebase_auth.verify_id_token(id_token)
            uid = decoded_token["uid"]
        except Exception as e:
            logger.error(f"Firebase token verification failed: {e}")
            raise exceptions.AuthenticationFailed("Invalid Firebase token")

        user = User.objects.filter(firebase_uid=uid).first()
        
        if user:
            # User exists in DB; standard behavior
            user.is_transient = False
            return (user, None)
        
        # User NOT in DB; return a transient instance so 'create' can access UID
        transient_user = User(
            firebase_uid=uid,
            email=decoded_token.get("email"),
        )
        # Custom attribute to help the Permission class distinguish status
        transient_user.is_transient = True 
        return (transient_user, None)


class FirebaseAuthMiddleware:
    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        query_string = scope.get("query_string", b"").decode()
        params = parse_qs(query_string)
        token_list = params.get("token", [])

        scope['user'] = None

        if token_list:
            id_token = token_list[0]
            try:
                decoded = firebase_auth.verify_id_token(id_token)
                uid = decoded["uid"]

                user = await database_sync_to_async(User.objects.filter(firebase_uid=uid).first)()
                if user:
                    scope['user'] = user
            except Exception as e:
                scope['user'] = None

=======
import logging
from rest_framework import authentication, exceptions
from firebase_admin import auth as firebase_auth
from django_app.models import User
from urllib.parse import parse_qs
from channels.db import database_sync_to_async
from django.contrib.auth.models import AnonymousUser


logger = logging.getLogger(__name__)

class FirebaseAuthentication(authentication.BaseAuthentication):
    def authenticate(self, request):
        auth_header = request.headers.get("Authorization")
        if not auth_header:
            return None

        parts = auth_header.split()
        if len(parts) != 2 or parts[0].lower() != "bearer":
            raise exceptions.AuthenticationFailed("Invalid Authorization header format")

        id_token = parts[1]
        try:
            decoded_token = firebase_auth.verify_id_token(id_token)
            uid = decoded_token["uid"]
        except Exception as e:
            logger.error(f"Firebase token verification failed: {e}")
            raise exceptions.AuthenticationFailed("Invalid Firebase token")

        user = User.objects.filter(firebase_uid=uid).first()
        
        if user:
            # User exists in DB; standard behavior
            user.is_transient = False
            return (user, None)
        
        # User NOT in DB; return a transient instance so 'create' can access UID
        transient_user = User(
            firebase_uid=uid,
            email=decoded_token.get("email"),
        )
        # Custom attribute to help the Permission class distinguish status
        transient_user.is_transient = True 
        return (transient_user, None)


class FirebaseAuthMiddleware:
    def __init__(self, app):
        self.app = app

    async def __call__(self, scope, receive, send):
        query_string = scope.get("query_string", b"").decode()
        params = parse_qs(query_string)
        token_list = params.get("token", [])

        scope['user'] = AnonymousUser()

        if token_list:
            id_token = token_list[0]
            try:
                decoded = firebase_auth.verify_id_token(id_token)
                uid = decoded["uid"]

                user = await database_sync_to_async(User.objects.filter(firebase_uid=uid).first)()
                if user:
                    scope['user'] = user
            except Exception as e:
                scope['user'] = AnonymousUser()

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
        return await self.app(scope, receive, send)