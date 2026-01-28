from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework import authentication, exceptions
from rest_framework.decorators import action
from firebase_admin import auth as firebase_auth
from django_app.models import User
from ..serializers import UserSerializer


class FirebaseAuthentication(authentication.BaseAuthentication):
    """
    Authenticate requests using Firebase ID tokens.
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
            decoded_token = firebase_auth.verify_id_token(id_token)
            uid = decoded_token["uid"]
        except Exception:
            raise exceptions.AuthenticationFailed("Invalid Firebase token")

        # Get or create user
        user, _ = User.objects.get_or_create(
            firebase_uid=uid,
            defaults={
                "username": f"user_{uuid.uuid4().hex[:8]}",
                "display_name": decoded_token.get("name", ""),
                "email": decoded_token.get("email", None),
            },
        )

        return (user, None)


import uuid


class UserViewSet(viewsets.ModelViewSet):
    """
    Users are always tied to Firebase UID. PATCH requests update them.
    """

    serializer_class = UserSerializer
    authentication_classes = [FirebaseAuthentication]
    permission_classes = [permissions.IsAuthenticated]

    def get_queryset(self):
        if getattr(self, "swagger_fake_view", False):
            return User.objects.none()

        user = self.request.user
        if not user.is_authenticated:
            return User.objects.none()

        return User.objects.filter(firebase_uid=user.firebase_uid)

    def get_object(self):
        return self.request.user

    def list(self, request, *args, **kwargs):
        # Return only the authenticated user
        serializer = self.get_serializer(request.user)
        return Response(serializer.data)

    def create(self, request, *args, **kwargs):
        return Response({"detail": "User already created automatically"}, status=200)

    def partial_update(self, request, *args, **kwargs):
        """
        Allow updates (PATCH) to the authenticated user.
        """
        user = self.get_object()
        serializer = self.get_serializer(user, data=request.data, partial=True)
        serializer.is_valid(raise_exception=True)
        serializer.save()
        return Response(serializer.data)

    @action(detail=False, methods=["get", "patch"])
    def me(self, request):
        user = request.user
        if request.method == "PATCH":
            print("Incoming PATCH data:", request.data)
            serializer = self.get_serializer(user, data=request.data, partial=True)
            if not serializer.is_valid():
                print("Serializer errors:", serializer.errors)
                return Response(serializer.errors, status=400)
            serializer.save()
            return Response(serializer.data)
        serializer = self.get_serializer(user)
        return Response(serializer.data)

