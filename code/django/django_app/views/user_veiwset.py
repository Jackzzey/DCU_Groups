import logging
import uuid
from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from moodle_integration.services import *
from django.db.models import Q
from django_app.models import User, Group, Membership
from ..serializers import UserSerializer, GroupSerializer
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

    @action(detail=False, methods=["get"], url_path="me/groups/owned")
    def my_groups_owned(self, request):
        user_uid = getattr(request.user, "firebase_uid", "N/A")
        groups = (
            Group.objects.filter(
                memberships__user__firebase_uid=user_uid,
                memberships__role=Membership.ROLE_LEADER,
            )
            .prefetch_related("categories", "memberships__user")
            .distinct()
        )
        serializer = GroupSerializer(groups, many=True)
        data = serializer.data

        return Response(data)

    @action(detail=False, methods=["get"], url_path="me/groups/joined")
    def my_groups_joined(self, request):
        user_uid = getattr(request.user, "firebase_uid", "N/A")
        groups = (
            Group.objects.filter(memberships__user__firebase_uid=user_uid)
            .exclude(memberships__role=Membership.ROLE_LEADER)
            .prefetch_related("categories", "memberships__user")
            .distinct()
        )

        serializer = GroupSerializer(groups, many=True)
        return Response(serializer.data)

    # needs implementation
    @action(detail=False, methods=["get"], url_path="me/groups/joined")
    def my_groups_suggested(self, request):
        user_uid = getattr(request.user, "firebase_uid", "N/A")
        groups = (
            Group.objects.exclude(memberships__user__firebase_uid=user_uid)
            .prefetch_related("categories", "memberships__user")
            .distinct()[:10]
        )
        serializer = GroupSerializer(groups, many=True)
        return Response(serializer.data)

    @action(detail=False, methods=["get"], url_path=r"me/courses/(?P<course_id>[0-9]+)")
    def me_course(self, request, course_id=None):
        user = request.user
        courses = get_users_courses(user_id=user.academic_profile.moodle_id)
        course = next((c for c in courses if str(c.get("id")) == str(course_id)), None)
        if not course:
            return Response(
                {"detail": "Course not found."}, status=status.HTTP_404_NOT_FOUND
            )
        return Response(course, status=status.HTTP_200_OK)

    @action(
        detail=False,
        methods=["get"],
        url_path=r"me/courses/(?P<course_id>[0-9]+)/assignments",
    )
    def me_course(self, request, course_id=None):
        user = request.user
        courses = get_users_courses_with_assignments(
            user_id=user.academic_profile.moodle_id
        )
        course = next((c for c in courses if str(c.get("id")) == str(course_id)), None)
        if not course:
            return Response(
                {"detail": "Course not found."}, status=status.HTTP_404_NOT_FOUND
            )
        return Response(course, status=status.HTTP_200_OK)

    @action(
        detail=False,
        methods=["get"],
        url_path=r"me/courses/(?P<course_id>[0-9]+)/assignments/(?P<assignment_id>[0-9]+)",
    )
    def me_course_assignment(self, request, course_id=None, assignment_id=None):
        try:
            course_id = int(course_id)
            assignment_id = int(assignment_id)
        except (TypeError, ValueError):
            return Response(
                {"detail": "Invalid course or assignment ID."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        assignments = get_course_assignments(course_id)
        if not assignments:
            return Response(
                {"detail": "No assignments found for this course."},
                status=status.HTTP_404_NOT_FOUND,
            )
        assignment = next(
            (a for a in assignments if a.get("id") == assignment_id), None
        )
        if not assignment:
            return Response(
                {"detail": "Assignment not found in this course."},
                status=status.HTTP_404_NOT_FOUND,
            )
        return Response(assignment, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="me/courses")
    def me_courses(self, request):
        user = request.user
        courses = get_users_courses(user_id=user.academic_profile.moodle_id)
        return Response(courses, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="me/activities")
    def me_activities(self, request):
        user = request.user
        courses_with_assignments = get_users_courses_with_assignments(
            user_id=user.academic_profile.moodle_id
        )
        activities = []
        for course in courses_with_assignments:
            for assignment in course.get("assignments", []):
                assignment["courseName"] = course["fullname"]
                activities.append(assignment)
        return Response(activities, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="me/courses/activities")
    def me_courses_activities(self, request):
        user = request.user
        courses_with_assignments = get_users_courses_with_assignments(
            user_id=user.academic_profile.moodle_id
        )
        return Response(courses_with_assignments, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="search")
    def search(self, request):
        query = request.query_params.get("q", "").strip()
        logger.info(f"User search requested by {request.user} with query: '{query}'")

        if not query:
            logger.info("Empty search query, returning empty list")
            return Response([])

        users = (
            User.objects.filter(
                Q(display_name__icontains=query)
                | Q(username__icontains=query)
                | Q(email__icontains=query)
            )
            .exclude(firebase_uid=request.user.firebase_uid)
            .values("firebase_uid", "display_name")[:10]
        )

        logger.info(
            f"Search returned {users.count() if hasattr(users, 'count') else len(users)} users"
        )
        return Response(list(users))
