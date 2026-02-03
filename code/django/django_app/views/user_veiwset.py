import logging
import uuid
from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action

from django_app.models import User
from ..serializers import UserSerializer
from django_app.auth.firebase import FirebaseAuthentication

logger = logging.getLogger(__name__)


class IsFirebaseAuthenticatedForCreate(permissions.BasePermission):
    """
    Allows 'create' if the Firebase token is valid (even if no DB user exists).
    Requires a DB user (non-transient) for all other actions.
    """

    def has_permission(self, request, view):
        logger.info(f"[Permission] Checking permission for action '{view.action}'")
        logger.info(f"[Permission] request.user: {request.user}")
        if not request.user or not hasattr(request.user, "firebase_uid"):
            logger.warning("[Permission] No firebase_uid on request.user → Denying")
            return False

        if view.action == "create":
            logger.info("[Permission] Action is 'create' → Allowing")
            return True

        exists = User.objects.filter(firebase_uid=request.user.firebase_uid).exists()
        logger.info(
            f"[Permission] DB user exists for UID {request.user.firebase_uid}: {exists}"
        )
        return exists


class UserViewSet(viewsets.ModelViewSet):
    serializer_class = UserSerializer
    authentication_classes = [FirebaseAuthentication]
    permission_classes = [IsFirebaseAuthenticatedForCreate]

    def get_queryset(self):
        if getattr(self.request.user, "is_transient", True):
            return User.objects.none()
        return User.objects.filter(firebase_uid=self.request.user.firebase_uid)

    def get_object(self):
        return self.request.user

    def create(self, request, *args, **kwargs):
        firebase_uid = request.user.firebase_uid

        db_user = User.objects.filter(firebase_uid=firebase_uid).first()
        if db_user:
            serializer = self.get_serializer(db_user)
            return Response(serializer.data, status=status.HTTP_200_OK)

        data = request.data.copy()
        data["firebase_uid"] = firebase_uid
        data["email"] = getattr(request.user, "email", None)
        data["username"] = data.get("username", f"user_{uuid.uuid4().hex[:8]}")

        serializer = self.get_serializer(data=data)
        serializer.is_valid(raise_exception=True)
        serializer.save()

        logger.info(f"Created new DB user for Firebase UID: {firebase_uid}")
        return Response(serializer.data, status=status.HTTP_201_CREATED)

    @action(detail=False, methods=["get", "patch"])
    def me(self, request):
        user = request.user

        if request.method == "PATCH":
            serializer = self.get_serializer(user, data=request.data, partial=True)
            serializer.is_valid(raise_exception=True)
            serializer.save()
            return Response(serializer.data)

        serializer = self.get_serializer(user)
        return Response(serializer.data)
