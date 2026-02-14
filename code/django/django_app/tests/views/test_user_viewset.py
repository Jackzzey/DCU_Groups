import uuid
from unittest.mock import patch
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APITestCase
from django_app.models import (
    User,
    AcademicProfile,
    StudyProfile,
    GroupRoleProfile,
    Group,
    Membership,
)


class UserViewSetTests(APITestCase):
    def setUp(self):
        self.test_users = []

        self.test_users.append(
            self.create_test_user(
                username="testuser",
                email="test@example.com",
                firebase_uid="test-uid-123",
                moodle_id=55,
                display_name="Test User",
            )
        )

        self.test_users.append(
            self.create_test_user(
                username="otheruser",
                email="other@example.com",
                firebase_uid="other-uid-456",
                moodle_id=56,
                display_name="Other Person",
            )
        )

        self.test_users.append(
            self.create_test_user(
                username="stranger",
                email="stranger@example.com",
                firebase_uid="stranger-uid-789",
                moodle_id=57,
                display_name="Stranger User",
            )
        )

        self.user = self.test_users[0]
        self.other_user = self.test_users[1]
        self.stranger = self.test_users[2]

        self.group_owned = Group.objects.create(name="Owned Group", leader=self.user)
        Membership.objects.create(
            user=self.user, group=self.group_owned, role=Membership.ROLE_LEADER
        )

        self.group_joined = Group.objects.create(
            name="Joined Group", leader=self.other_user
        )
        Membership.objects.create(
            user=self.user, group=self.group_joined, role=Membership.ROLE_MEMBER
        )

        self.suggested_group = Group.objects.create(
            name="Suggested Group", leader=self.stranger
        )

    def create_test_user(
        self, username, email, firebase_uid, moodle_id, display_name=None
    ):
        acad = AcademicProfile.objects.create(moodle_id=moodle_id, year=1, degree="CS")
        stud = StudyProfile.objects.create(
            style="solo", focus=0.5, collaboration=0.5, urgency=0.5
        )
        role = GroupRoleProfile.objects.create(
            leadership=5, collaboration=5, creativity=5, reliability=5
        )

        return User.objects.create(
            username=username,
            email=email,
            firebase_uid=firebase_uid,
            display_name=display_name or username,
            academic_profile=acad,
            study_profile=stud,
            group_role_profile=role,
        )

    def test_permission_denied_for_transient_user_on_restricted_action(self):
        mock_transient = type(
            "User", (), {"firebase_uid": "transient-999", "is_transient": True}
        )
        self.client.force_authenticate(user=mock_transient)
        response = self.client.get(reverse("user-me"))
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_create_user_idempotency(self):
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
        )
        self.client.force_authenticate(user=mock_new_user)
        payload = {
            "firebase_uid": unique_uid,
            "display_name": "New User",
            "academic_profile": {
                "moodle_id": 9999,
                "year": 1,
                "degree": "Math",
                "courses": [],
            },
            "study_profile": {
                "style": "solo",
                "focus": 0.5,
                "collaboration": 0.5,
                "urgency": 0.5,
                "availability": {
                    "days": ["mon", "wed"],
                    "time_range": {"start_time": "2", "end_time": "5"},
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

    def test_me_get_success(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["display_name"], self.user.display_name)

    def test_me_patch_success(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.patch(
            reverse("user-me"), {"display_name": "Updated Name"}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.user.refresh_from_db()
        self.assertEqual(self.user.display_name, "Updated Name")

    def test_my_groups_owned(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-my-groups-owned"))
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["name"], "Owned Group")

    def test_my_groups_joined(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-my-groups-joined"))
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["name"], "Joined Group")

    def test_my_groups_suggested(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-my-groups-suggested"))
        group_names = [g["name"] for g in response.data]
        self.assertIn("Suggested Group", group_names)
        self.assertNotIn("Owned Group", group_names)

    @patch("django_app.views.user_viewset.get_users_courses")
    def test_me_courses_success(self, mock_courses):
        mock_courses.return_value = [{"id": 101, "fullname": "Moodle Course"}]
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-me-courses"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data[0]["fullname"], "Moodle Course")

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

    def test_search_users_filters_correctly(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-search"), {"q": "Other"})
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["display_name"], self.other_user.display_name)

    def test_search_excludes_self(self):
        self.client.force_authenticate(user=self.user)
        response = self.client.get(reverse("user-search"), {"q": "testuser"})
        self.assertEqual(len(response.data), 0)
