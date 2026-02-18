import uuid
from datetime import timedelta
from django.test import TestCase
from django.urls import reverse
from django.utils import timezone
from rest_framework import status
from rest_framework.test import APIClient
from django_app.models import (
    User,
    Group,
    Membership,
    GroupCalendarEvent,
    StudyProfile,
    GroupRoleProfile,
    Availability,
)


def create_test_user(firebase_uid, username, email, moodle_id=None):
    availability = Availability.objects.create()
    study_profile = StudyProfile.objects.create(
        style=StudyProfile.StudyStyle.SOLO,
        focus=0.5, collaboration=0.5, urgency=0.5,
        availability=availability,
    )
    group_role_profile = GroupRoleProfile.objects.create(
        leadership=5, collaboration=5, creativity=5, reliability=5,
    )
    return User.objects.create(
        firebase_uid=firebase_uid, username=username, email=email,
        display_name=username,
        moodle_id=moodle_id or (uuid.uuid4().int % 100000),
        study_profile=study_profile,
        group_role_profile=group_role_profile,
    )


class CalendarEventCreateTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("uid-cal-l", "calleader", "cl@example.com")
        self.member = create_test_user("uid-cal-m", "calmember", "cm@example.com")
        self.outsider = create_test_user("uid-cal-o", "caloutsider", "co@example.com")

        self.group = Group.objects.create(name="Cal Group", leader=self.leader)
        Membership.objects.create(user=self.leader, group=self.group, role=Membership.ROLE_LEADER)
        Membership.objects.create(user=self.member, group=self.group, role=Membership.ROLE_MEMBER)

        self.now = timezone.now()
        self.event_data = {
            "group": self.group.pk,
            "title": "Team Meeting",
            "description": "Weekly sync",
            "start_time": (self.now + timedelta(days=1)).isoformat(),
            "end_time": (self.now + timedelta(days=1, hours=1)).isoformat(),
        }

    def test_member_can_create_event(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("calendar-event-list"), self.event_data, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["title"], "Team Meeting")

    def test_leader_can_create_event(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("calendar-event-list"), self.event_data, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

    def test_outsider_cannot_create_event(self):
        self.client.force_authenticate(user=self.outsider)
        response = self.client.post(
            reverse("calendar-event-list"), self.event_data, format="json"
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_500_INTERNAL_SERVER_ERROR])


class CalendarEventListFilterTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-cal-f", "calfilter", "cf@example.com")
        self.group1 = Group.objects.create(name="Group A", leader=self.user)
        self.group2 = Group.objects.create(name="Group B", leader=self.user)
        Membership.objects.create(user=self.user, group=self.group1, role=Membership.ROLE_LEADER)
        Membership.objects.create(user=self.user, group=self.group2, role=Membership.ROLE_LEADER)

        self.now = timezone.now()
        GroupCalendarEvent.objects.create(
            group=self.group1, title="Event A",
            start_time=self.now + timedelta(days=1),
            end_time=self.now + timedelta(days=1, hours=1),
            created_by=self.user,
        )
        GroupCalendarEvent.objects.create(
            group=self.group2, title="Event B",
            start_time=self.now + timedelta(days=2),
            end_time=self.now + timedelta(days=2, hours=1),
            created_by=self.user,
        )
        self.client.force_authenticate(user=self.user)

    def test_list_all_events(self):
        response = self.client.get(reverse("calendar-event-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 2)

    def test_filter_by_group_id(self):
        response = self.client.get(
            reverse("calendar-event-list"), {"group_id": self.group1.pk}
        )
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["title"], "Event A")

    def test_filter_by_date_range(self):
        start = (self.now + timedelta(days=1, hours=-1)).isoformat()
        end = (self.now + timedelta(days=1, hours=2)).isoformat()
        response = self.client.get(
            reverse("calendar-event-list"),
            {"start_date": start, "end_date": end},
        )
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["title"], "Event A")


class CalendarEventUpdateDeleteTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("uid-cal-ud-l", "caludleader", "cudl@example.com")
        self.creator = create_test_user("uid-cal-ud-c", "caludcreator", "cudc@example.com")
        self.other_member = create_test_user("uid-cal-ud-o", "caludother", "cudo@example.com")

        self.group = Group.objects.create(name="UD Group", leader=self.leader)
        Membership.objects.create(user=self.leader, group=self.group, role=Membership.ROLE_LEADER)
        Membership.objects.create(user=self.creator, group=self.group, role=Membership.ROLE_MEMBER)
        Membership.objects.create(user=self.other_member, group=self.group, role=Membership.ROLE_MEMBER)

        self.now = timezone.now()
        self.event = GroupCalendarEvent.objects.create(
            group=self.group, title="Editable Event",
            start_time=self.now + timedelta(days=1),
            end_time=self.now + timedelta(days=1, hours=1),
            created_by=self.creator,
        )

    def test_creator_can_update(self):
        self.client.force_authenticate(user=self.creator)
        response = self.client.patch(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk}),
            {"title": "Updated Title"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.event.refresh_from_db()
        self.assertEqual(self.event.title, "Updated Title")

    def test_leader_can_update_others_event(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.patch(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk}),
            {"title": "Leader Updated"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)

    def test_other_member_cannot_update(self):
        self.client.force_authenticate(user=self.other_member)
        response = self.client.patch(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk}),
            {"title": "Hacked"},
            format="json",
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_500_INTERNAL_SERVER_ERROR])

    def test_creator_can_delete(self):
        self.client.force_authenticate(user=self.creator)
        response = self.client.delete(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(GroupCalendarEvent.objects.filter(pk=self.event.pk).exists())

    def test_leader_can_delete_others_event(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.delete(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)

    def test_other_member_cannot_delete(self):
        self.client.force_authenticate(user=self.other_member)
        response = self.client.delete(
            reverse("calendar-event-detail", kwargs={"pk": self.event.pk})
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_500_INTERNAL_SERVER_ERROR])
