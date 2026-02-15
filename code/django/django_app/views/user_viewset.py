import logging
import uuid
from rest_framework import viewsets, permissions, status
from rest_framework.response import Response
from rest_framework.decorators import action
from moodle_integration.services import *
from django.db.models import Q
from django_app.models import User, Group, Membership, FriendRequest
from django_app.serializers import UserSerializer, GroupSerializer
from django_app.auth.firebase import FirebaseAuthentication
from requests import RequestException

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
            logger.warning("[Permission] No firebase_uid on request.user -> Denying")
            return False

        if view.action == "create":
            logger.info("[Permission] Action is 'create' -> Allowing")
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
    @action(detail=False, methods=["get"], url_path="me/groups/suggested")
    def my_groups_suggested(self, request):
        user_uid = getattr(request.user, "firebase_uid", "N/A")
        groups = (
            Group.objects.exclude(memberships__user__firebase_uid=user_uid)
            .prefetch_related("categories", "memberships__user")
            .distinct()[:10]
        )
        serializer = GroupSerializer(groups, many=True)
        return Response(serializer.data)

    @action(
        detail=False,
        methods=["get"],
        url_path=r"me/courses/(?P<course_id>[0-9]+)/assignments/(?P<assignment_id>[0-9]+)/groups",
    )
    def assignment_groups(self, request, course_id=None, assignment_id=None, pk=None):
        user = request.user
        firebase_uid = getattr(user, "firebase_uid", "unknown")
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            groups = (
                get_assignment_groups(
                    course_id=course_id,
                    assignment_id=assignment_id,
                    user_id=moodle_id,
                    is_teacher=request.user.is_staff,
                )
                or []
            )
            if not groups:
                return Response(
                    {"detail": "Groups not found."}, status=status.HTTP_404_NOT_FOUND
                )
        except ValueError as e:
            logger.warning(
                f"Assignment not found for user {firebase_uid}, course {course_id}, assignment {assignment_id}"
            )
            return Response({"detail": str(e)}, status=status.HTTP_404_NOT_FOUND)
        except RequestException as e:
            logger.error(f"Moodle network error for user {firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch groups from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching groups for user {firebase_uid}: {e}"
            )
            return Response(
                {"detail": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

        return Response({"groups": groups}, status=status.HTTP_200_OK)

    @action(
        detail=False,
        methods=["get"],
        url_path=r"me/courses/(?P<course_id>[0-9]+)/assignments/(?P<assignment_id>[0-9]+)/groups/fetch_or_create",
    )
    def fetch_or_create_from_moodle_groups(
        self, request, course_id=None, assignment_id=None, pk=None
    ):
        user = request.user
        firebase_uid = getattr(user, "firebase_uid", "unknown")
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            moodle_groups = (
                get_assignment_groups(
                    course_id=course_id,
                    assignment_id=assignment_id,
                    user_id=moodle_id,
                    is_teacher=request.user.is_staff,
                )
                or []
            )

            if not moodle_groups:
                return Response(
                    {"detail": "Groups not found."}, status=status.HTTP_404_NOT_FOUND
                )
            synced_groups = self._translate_moodle_to_db(
                user, moodle_groups, assignment_id
            )
            serializer = GroupSerializer(synced_groups, many=True)
            return Response({"groups": serializer.data}, status=status.HTTP_200_OK)
        except ValueError as e:
            logger.warning(f"Assignment not found: {course_id}/{assignment_id}")
            return Response({"detail": str(e)}, status=status.HTTP_404_NOT_FOUND)
        except RequestException as e:
            logger.error(f"Moodle network error for user {firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch groups from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(f"Unexpected error: {e}")
            return Response(
                {"detail": str(e)}, status=status.HTTP_500_INTERNAL_SERVER_ERROR
            )

    def _translate_moodle_to_db(self, user, moodle_groups, assignment_id):
        synced_groups = []
        for g_data in moodle_groups:
            group, created = Group.objects.update_or_create(
                moodle_id=g_data["id"],
                defaults={
                    "name": g_data.get("name", f"Moodle Group {g_data['id']}"),
                    "type": Group.TYPE_ACADEMIC,
                },
            )
            members_list = g_data.get("members", [])

            for member_entry in members_list:
                user_ids = member_entry.get("userids", [])
                for m_id in user_ids:
                    try:
                        member_user = User.objects.get(moodle_id=m_id)
                        Membership.objects.get_or_create(
                            user=member_user,
                            group=group,
                            defaults={"role": Membership.ROLE_MEMBER},
                        )
                    except User.DoesNotExist:
                        logger.warning(f"Moodle user {m_id} not found in local DB.")
                        continue
            
            if not group.leader and group.memberships.exists():
                first_member = group.memberships.order_by("joined_at").first()
                group.leader = first_member.user
                first_member.role = Membership.ROLE_LEADER
                first_member.save()
                group.save()

            synced_groups.append(group)
        return synced_groups

    @action(detail=False, methods=["get"], url_path=r"me/courses/(?P<course_id>[0-9]+)")
    def me_course(self, request, course_id=None):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            courses = get_users_courses(user_id=moodle_id) or []
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch courses from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching courses for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching courses."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
        courses = [c for c in courses if isinstance(c, dict)]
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
    def me_course_assignments(self, request, course_id=None):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            courses = get_users_courses_with_assignments(user_id=moodle_id) or []
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch assignments from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching assignments for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching assignments."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
        courses = [c for c in courses if isinstance(c, dict)]
        course = next((c for c in courses if str(c.get("id")) == str(course_id)), None)
        if not course:
            return Response(
                {"detail": "Course not found."}, status=status.HTTP_404_NOT_FOUND
            )
        if "assignments" not in course or not isinstance(course["assignments"], list):
            course["assignments"] = []
        return Response(course, status=status.HTTP_200_OK)

    @action(
        detail=False,
        methods=["get"],
        url_path=r"me/courses/(?P<course_id>[0-9]+)/assignments/(?P<assignment_id>[0-9]+)",
    )
    def me_course_assignment(self, request, course_id=None, assignment_id=None):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)

        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )

        try:
            courses = get_users_courses_with_assignments(user_id=moodle_id) or []
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch assignments from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching assignments for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching assignments."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

        courses = [c for c in courses if isinstance(c, dict)]

        course = next(
            (c for c in courses if str(c.get("id")) == str(course_id)),
            None,
        )
        if not course:
            return Response(
                {"detail": "Course not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        assignments = course.get("assignments", [])
        assignment = next(
            (a for a in assignments if str(a.get("id")) == str(assignment_id)),
            None,
        )

        if not assignment:
            return Response(
                {"detail": "Assignment not found."},
                status=status.HTTP_404_NOT_FOUND,
            )

        return Response(assignment, status=status.HTTP_200_OK)
    @action(detail=False, methods=["get"], url_path="me/courses/(?P<course_id>[^/.]+)/is_teacher")
    def is_teacher(self, request, course_id=None):
        user = request.user
        
        moodle_id = getattr(user, "moodle_id", None)



        if not moodle_id:
            return Response(
                {"is_teacher": False, "reason": "No Moodle ID"},
                status=status.HTTP_200_OK,
            )
        
        
        
        try:
            
            result = get_is_teacher(user_id=moodle_id, course_id=int(course_id)) or []
            logger.info(f"Capabilities result for user {moodle_id} in course {course_id}: {result}")
            
        except Exception as e:
            return Response(
                {"detail": "Failed to check capabilities"},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        is_teacher = result
        

        return Response(
            {"is_teacher": is_teacher},
            status=status.HTTP_200_OK,
        )



    @action(detail=False, methods=["get"], url_path="me/courses")
    def me_courses(self, request):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            courses = get_users_courses(user_id=moodle_id) or []
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch courses from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching Moodle courses for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching courses."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

        if not courses:
            return Response(
                {"detail": "No courses or Moodle unreachable."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        safe_courses = [c for c in courses if isinstance(c, dict)]
        return Response(safe_courses, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="me/activities")
    def me_activities(self, request):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            courses_with_assignments = (
                get_users_courses_with_assignments(user_id=moodle_id) or []
            )
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch activities from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching Moodle activities for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching activities."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )

        if not courses_with_assignments:
            return Response(
                {"detail": "No courses or Moodle unreachable."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        activities = []
        for course in courses_with_assignments:
            if not course or not isinstance(course, dict):
                continue
            course_name = course.get("fullname", "Unknown Course")
            for assignment in course.get("assignments") or []:
                if not assignment or not isinstance(assignment, dict):
                    continue
                assignment["courseName"] = course_name
                activities.append(assignment)
        return Response(activities, status=status.HTTP_200_OK)

    @action(detail=False, methods=["get"], url_path="me/courses/activities")
    def me_courses_activities(self, request):
        user = request.user
        moodle_id = getattr(user, "moodle_id", None)
        if not moodle_id:
            logger.warning(f"User {user.firebase_uid} has no Moodle ID")
            return Response(
                {"detail": "Moodle ID not set for user."},
                status=status.HTTP_400_BAD_REQUEST,
            )
        try:
            courses_with_assignments = (
                get_users_courses_with_assignments(user_id=moodle_id) or []
            )
        except RequestException as e:
            logger.error(f"Moodle network error for user {user.firebase_uid}: {e}")
            return Response(
                {"detail": "Failed to fetch courses and assignments from Moodle."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        except Exception as e:
            logger.exception(
                f"Unexpected error fetching courses for user {user.firebase_uid}: {e}"
            )
            return Response(
                {"detail": "Unexpected error fetching courses and assignments."},
                status=status.HTTP_500_INTERNAL_SERVER_ERROR,
            )
        safe_courses = []
        for course in courses_with_assignments:
            if not isinstance(course, dict):
                continue
            course.setdefault("assignments", [])
            safe_courses.append(course)
        if not safe_courses:
            return Response(
                {"detail": "Moodle unreachable or no courses found."},
                status=status.HTTP_502_BAD_GATEWAY,
            )
        return Response(safe_courses, status=status.HTTP_200_OK)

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
    @action(detail=False, methods=["get"], url_path="me/friends")
    def my_friends(self, request):
        user = request.user
        friends = user.friends.all()
        
        friends_data = [
            {
                "firebase_uid": friend.firebase_uid,
                "display_name": friend.display_name,
                "bio": friend.bio,
                "pronouns": friend.pronouns,
            }
            for friend in friends
        ]
        
        return Response(friends_data, status=status.HTTP_200_OK)
    
    @action(detail=False, methods=["delete"], url_path="me/friends/(?P<friend_uid>[^/.]+)")
    def remove_friend(self, request, friend_uid=None):
        user = request.user
        
        try:
            friend = User.objects.get(firebase_uid=friend_uid)
        except User.DoesNotExist:
            return Response(
                {"detail": "User not found"},
                status=status.HTTP_404_NOT_FOUND
            )
        
        if not user.friends.filter(firebase_uid=friend_uid).exists():
            return Response(
                {"detail": "Not friends with this user"},
                status=status.HTTP_400_BAD_REQUEST
            )
        
        user.friends.remove(friend)
        
        logger.info(
            f"User {user.firebase_uid} removed friend {friend_uid}"
        )
        
        return Response(
            {"detail": "Friend removed successfully"},
            status=status.HTTP_200_OK
        )
    
    @action(detail=False, methods=["get"], url_path="me/friend-requests/received")
    def received_friend_requests(self, request):
        user = request.user
        requests = FriendRequest.objects.filter(
            to_user=user,
            status=FriendRequest.STATUS_PENDING
        ).select_related('from_user')
        
        requests_data = [
            {
                "id": req.id,
                "from_user": req.from_user.firebase_uid,
                "from_user_display_name": req.from_user.display_name,
                "created_at": req.created_at,
            }
            for req in requests
        ]
        
        return Response(requests_data, status=status.HTTP_200_OK)
    
    @action(detail=False, methods=["get"], url_path="me/friend-requests/sent")
    def sent_friend_requests(self, request):
        user = request.user
        requests = FriendRequest.objects.filter(
            from_user=user,
            status=FriendRequest.STATUS_PENDING
        ).select_related('to_user')
        
        requests_data = [
            {
                "id": req.id,
                "to_user": req.to_user.firebase_uid,
                "to_user_display_name": req.to_user.display_name,
                "created_at": req.created_at,
            }
            for req in requests
        ]
        
        return Response(requests_data, status=status.HTTP_200_OK)
