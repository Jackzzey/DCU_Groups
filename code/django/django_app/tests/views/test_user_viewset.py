import uuid
from unittest.mock import patch, MagicMock
from django.test import TestCase
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient
from django_app.models import (
    User,
    Group,
    Membership,
    FriendRequest,
    StudyProfile,
    GroupRoleProfile,
    Availability,
    Grouping,
)

def create_test_user(firebase_uid, username, email, moodle_id=None):
    availability = Availability.objects.create()
    study_profile = StudyProfile.objects.create(
        style=StudyProfile.StudyStyle.SOLO,
        focus=0.5,
        collaboration=0.5,
        urgency=0.5,
        availability=availability,
    )
    group_role_profile = GroupRoleProfile.objects.create(
        leadership=5,
        collaboration=5,
        creativity=5,
        reliability=5,
    )
    return User.objects.create(
        firebase_uid=firebase_uid,
        username=username,
        email=email,
        display_name=username,
        moodle_id=moodle_id or (uuid.uuid4().int % 100000),
        study_profile=study_profile,
        group_role_profile=group_role_profile,
    )

class UserCreateTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-1", "testuser", "test@example.com", moodle_id=55)

    def test_create_existing_user_returns_200(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.post(reverse("user-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["firebase_uid"], self.user.firebase_uid)

    def test_create_new_user_success(self):
        unique_uid = f"new-uid-{uuid.uuid4().hex[:6]}"
        mock_new_user = type(
            "User",
            (),
            {"firebase_uid": unique_uid, "email": "new@test.com", "is_transient": True},
        )()
        self.client.force_authenticate(user=mock_new_user)
        payload = {
            "firebase_uid": unique_uid,
            "display_name": "New User",
            "moodle_id": 9999,
            "study_profile": {
                "style": "solo",
                "focus": 0.5,
                "collaboration": 0.5,
                "urgency": 0.5,
                "availability": {
                    "days": ["mon", "wed"],
                    "time_range": {"start_time": "02:00", "end_time": "05:00"},
                },
            },
            "group_role_profile": {
                "leadership": 5,
                "collaboration": 5,
                "creativity": 5,
                "reliability": 5,
            },
        }
        response = self.client.post(reverse("user-list"), payload, format="json")
        self.assertEqual(
            response.status_code,
            status.HTTP_201_CREATED,
            msg=f"Response data: {response.data}",
        )

    def test_create_user_without_display_name_fails(self):
        unique_uid = f"new-uid-{uuid.uuid4().hex[:6]}"
        mock_new_user = type(
            "User",
            (),
            {"firebase_uid": unique_uid, "email": "bad@test.com", "is_transient": True},
        )()
        self.client.force_authenticate(user=mock_new_user)
        payload = {"firebase_uid": unique_uid}
        response = self.client.post(reverse("user-list"), payload, format="json")
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

class UserMeTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-me", "meuser", "me@example.com", moodle_id=60)
        self.client.force_authenticate(user=self.user)

    def test_me_get_success(self):
        response = self.client.get(reverse("user-me"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["display_name"], self.user.display_name)

    def test_me_patch_display_name(self):
        response = self.client.patch(
            reverse("user-me"), {"display_name": "Updated Name"}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertEqual(self.user.display_name, "Updated Name")

    def test_me_patch_bio(self):
        response = self.client.patch(
            reverse("user-me"), {"bio": "Hello world"}, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertEqual(self.user.bio, "Hello world")

    def test_me_patch_pronouns(self):
        response = self.client.patch(
            reverse("user-me"), {"pronouns": "they/them"}, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertEqual(self.user.pronouns, "they/them")

    def test_me_unauthenticated_denied(self):
        self.client.force_authenticate(user=None)
        response = self.client.get(reverse("user-me"))
        self.assertIn(response.status_code, [status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN])

    def test_transient_user_denied_for_me(self):
        mock_transient = type(
            "User", (), {"firebase_uid": "transient-999", "is_transient": True}
        )()
        self.client.force_authenticate(user=mock_transient)
        response = self.client.get(reverse("user-me"))
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

class UserGroupsTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-grp", "groupuser", "grp@example.com")
        self.other = create_test_user("uid-other", "otheruser", "other@example.com")
        self.stranger = create_test_user("uid-stranger", "stranger", "stranger@example.com")
        self.client.force_authenticate(user=self.user)

        self.owned_group = Group.objects.create(name="Owned Group", leader=self.user)
        Membership.objects.create(user=self.user, group=self.owned_group, role=Membership.ROLE_LEADER)

        self.joined_group = Group.objects.create(name="Joined Group", leader=self.other)
        Membership.objects.create(user=self.other, group=self.joined_group, role=Membership.ROLE_LEADER)
        Membership.objects.create(user=self.user, group=self.joined_group, role=Membership.ROLE_MEMBER)

        self.suggested_group = Group.objects.create(name="Suggested Group", leader=self.stranger)
        Membership.objects.create(user=self.stranger, group=self.suggested_group, role=Membership.ROLE_LEADER)

        # Academic groups should be excluded from owned/joined/suggested
        self.academic_group = Group.objects.create(
            name="Academic Group", leader=self.user, type=Group.TYPE_ACADEMIC
        )
        Membership.objects.create(user=self.user, group=self.academic_group, role=Membership.ROLE_LEADER)

    def test_my_groups_owned(self):
        response = self.client.get(reverse("user-my-groups-owned"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Owned Group", names)
        self.assertNotIn("Academic Group", names)

    def test_my_groups_joined(self):
        response = self.client.get(reverse("user-my-groups-joined"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Joined Group", names)
        self.assertNotIn("Owned Group", names)

    def test_my_groups_suggested_excludes_own(self):
        response = self.client.get(reverse("user-my-groups-suggested"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Suggested Group", names)
        self.assertNotIn("Owned Group", names)
        self.assertNotIn("Joined Group", names)

    def test_my_groups_suggested_excludes_academic(self):
        response = self.client.get(reverse("user-my-groups-suggested"))
        names = [g["name"] for g in response.data]
        self.assertNotIn("Academic Group", names)

class UserMoodleTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-moodle", "moodleuser", "moodle@example.com", moodle_id=100)
        self.user_no_moodle = create_test_user("uid-nomoodle", "nomoodleuser", "nomoodle@example.com", moodle_id=None)
        self.user_no_moodle.moodle_id = None
        self.user_no_moodle.save()

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_courses_success(self, mock_courses):
        mock_courses.return_value = [{"id": 101, "fullname": "Moodle Course"}]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-courses"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data[0]["fullname"], "Moodle Course")

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_courses_no_moodle_id(self, mock_courses):
        self.client.force_authenticate(user=self.user_no_moodle)
        response = self.client.get(reverse("user-me-courses"))
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_courses_empty_returns_502(self, mock_courses):
        mock_courses.return_value = []
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-courses"))
        self.assertEqual(response.status_code, status.HTTP_502_BAD_GATEWAY)

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_activities_success(self, mock_activities):
        mock_activities.return_value = [
            {
                "id": 101,
                "fullname": "Course 1",
                "assignments": [{"id": 5, "name": "Quiz 1"}],
            }
        ]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-activities"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["name"], "Quiz 1")
        self.assertEqual(response.data[0]["courseName"], "Course 1")

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_activities_no_moodle_id(self, mock_activities):
        self.client.force_authenticate(user=self.user_no_moodle)
        response = self.client.get(reverse("user-me-activities"))
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_course_assignment_detail_success(self, mock_assignments):
        mock_assignments.return_value = [
            {"id": 101, "assignments": [{"id": 5, "name": "Quiz 1"}]}
        ]
        self.client.force_authenticate(user=self.user)
        url = reverse(
            "user-me-course-assignment", kwargs={"course_id": 101, "assignment_id": 5}
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["name"], "Quiz 1")

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_course_assignment_not_found(self, mock_assignments):
        mock_assignments.return_value = [
            {"id": 101, "assignments": [{"id": 5, "name": "Quiz 1"}]}
        ]
        self.client.force_authenticate(user=self.user)
        url = reverse(
            "user-me-course-assignment", kwargs={"course_id": 101, "assignment_id": 999}
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_course_assignment_course_not_found(self, mock_assignments):
        mock_assignments.return_value = [
            {"id": 101, "assignments": [{"id": 5, "name": "Quiz 1"}]}
        ]
        self.client.force_authenticate(user=self.user)
        url = reverse(
            "user-me-course-assignment", kwargs={"course_id": 999, "assignment_id": 5}
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    @patch("django_app.views.user_viewset.get_is_teacher")
    def test_is_teacher_true(self, mock_is_teacher):
        mock_is_teacher.return_value = True
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-is-teacher", kwargs={"course_id": 101}))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(response.data["is_teacher"])

    @patch("django_app.views.user_viewset.get_is_teacher")
    def test_is_teacher_false(self, mock_is_teacher):
        mock_is_teacher.return_value = False
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-is-teacher", kwargs={"course_id": 101}))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["is_teacher"])

    def test_is_teacher_no_moodle_id(self):
        self.client.force_authenticate(user=self.user_no_moodle)
        response = self.client.get(reverse("user-is-teacher", kwargs={"course_id": 101}))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(response.data["is_teacher"])

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_course_detail_success(self, mock_courses):
        mock_courses.return_value = [{"id": 101, "fullname": "Moodle Course"}]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-course", kwargs={"course_id": 101}))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["fullname"], "Moodle Course")

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_course_detail_not_found(self, mock_courses):
        mock_courses.return_value = [{"id": 101, "fullname": "Moodle Course"}]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-course", kwargs={"course_id": 999}))
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    @patch("django_app.views.user_viewset.get_users_courses_with_assignments")
    def test_me_course_assignments_success(self, mock_assignments):
        mock_assignments.return_value = [
            {"id": 101, "assignments": [{"id": 5, "name": "Quiz 1"}]}
        ]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-course-assignments", kwargs={"course_id": 101}))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["assignments"]), 1)

class FetchOrCreateServerGroupsTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-fetch", "fetchuser", "fetch@example.com", moodle_id=200)
        self.client.force_authenticate(user=self.user)

    def test_fetch_groups_when_grouping_exists(self):
        grouping = Grouping.objects.create(assignment_id=5)
        group = Group.objects.create(name="Server Group", type=Group.TYPE_ACADEMIC)
        grouping.groups.add(group)
        url = reverse(
            "user-fetch-or-create-server-groups",
            kwargs={"course_id": 101, "assignment_id": 5},
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

    def test_fetch_groups_when_grouping_not_exists(self):
        url = reverse(
            "user-fetch-or-create-server-groups",
            kwargs={"course_id": 101, "assignment_id": 999},
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

class AssignmentGroupsTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-asgn", "asgnuser", "asgn@example.com", moodle_id=300)
        self.user_no_moodle = create_test_user("uid-asgn-nm", "asgnnomu", "asgnnomu@example.com", moodle_id=None)
        self.user_no_moodle.moodle_id = None
        self.user_no_moodle.save()

    @patch("django_app.views.user_viewset.get_assignment_groups")
    def test_assignment_groups_success(self, mock_groups):
        mock_groups.return_value = [{"id": 1, "name": "Group A"}]
        self.client.force_authenticate(user=self.user)
        url = reverse(
            "user-assignment-groups",
            kwargs={"course_id": 101, "assignment_id": 5},
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["groups"]), 1)

    @patch("django_app.views.user_viewset.get_assignment_groups")
    def test_assignment_groups_empty(self, mock_groups):
        mock_groups.return_value = []
        self.client.force_authenticate(user=self.user)
        url = reverse(
            "user-assignment-groups",
            kwargs={"course_id": 101, "assignment_id": 5},
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_assignment_groups_no_moodle_id(self):
        self.client.force_authenticate(user=self.user_no_moodle)
        url = reverse(
            "user-assignment-groups",
            kwargs={"course_id": 101, "assignment_id": 5},
        )
        response = self.client.get(url)
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

class UserSearchTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-search", "searchuser", "search@example.com")
        self.other = create_test_user("uid-search2", "findme", "find@example.com")
        self.client.force_authenticate(user=self.user)

    def test_search_finds_user(self):
        response = self.client.get(reverse("user-search"), {"q": "findme"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["display_name"], "findme")

    def test_search_excludes_self(self):
        response = self.client.get(reverse("user-search"), {"q": "searchuser"})
        self.assertEqual(len(response.data), 0)

    def test_search_empty_query(self):
        response = self.client.get(reverse("user-search"), {"q": ""})
        self.assertEqual(len(response.data), 0)

    def test_search_no_match(self):
        response = self.client.get(reverse("user-search"), {"q": "zzzznonexistent"})
        self.assertEqual(len(response.data), 0)

    def test_search_by_email(self):
        response = self.client.get(reverse("user-search"), {"q": "find@example"})
        self.assertEqual(len(response.data), 1)

class UserFriendsTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-friends", "friendsuser", "friends@example.com")
        self.friend = create_test_user("uid-friend", "myfriend", "friend@example.com")
        self.user.friends.add(self.friend)
        self.client.force_authenticate(user=self.user)

    def test_my_friends_list(self):
        response = self.client.get(reverse("user-my-friends"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["firebase_uid"], self.friend.firebase_uid)

    def test_remove_friend_success(self):
        response = self.client.delete(
            reverse("user-remove-friend", kwargs={"friend_uid": self.friend.firebase_uid})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(self.user.friends.filter(firebase_uid=self.friend.firebase_uid).exists())

    def test_remove_friend_not_found(self):
        response = self.client.delete(
            reverse("user-remove-friend", kwargs={"friend_uid": "nonexistent-uid"})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_remove_friend_not_friends(self):
        other = create_test_user("uid-nonfriend", "nonfriend", "nonfriend@example.com")
        response = self.client.delete(
            reverse("user-remove-friend", kwargs={"friend_uid": other.firebase_uid})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_received_friend_requests(self):
        other = create_test_user("uid-sender", "sender", "sender@example.com")
        FriendRequest.objects.create(from_user=other, to_user=self.user)
        response = self.client.get(reverse("user-received-friend-requests"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

    def test_sent_friend_requests(self):
        other = create_test_user("uid-receiver", "receiver", "receiver@example.com")
        FriendRequest.objects.create(from_user=self.user, to_user=other)
        response = self.client.get(reverse("user-sent-friend-requests"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
