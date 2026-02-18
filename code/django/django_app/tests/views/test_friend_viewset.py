import uuid
from django.test import TestCase
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient
from django_app.models import (
    User,
    FriendRequest,
    StudyProfile,
    GroupRoleProfile,
    Availability,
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
        leadership=5, collaboration=5, creativity=5, reliability=5,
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


class FriendRequestSendTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user = create_test_user("uid-fr-1", "fruser1", "fr1@example.com")
        self.other = create_test_user("uid-fr-2", "fruser2", "fr2@example.com")
        self.client.force_authenticate(user=self.user)

    def test_send_friend_request_success(self):
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": self.other.firebase_uid},
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(
            FriendRequest.objects.filter(from_user=self.user, to_user=self.other).exists()
        )

    def test_send_friend_request_to_self(self):
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": self.user.firebase_uid},
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_send_friend_request_missing_uid(self):
        response = self.client.post(reverse("friend-request-send-friend-request"), {})
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_send_friend_request_to_nonexistent_user(self):
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": "nonexistent-uid"},
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_send_friend_request_already_friends(self):
        self.user.friends.add(self.other)
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": self.other.firebase_uid},
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_send_duplicate_friend_request(self):
        FriendRequest.objects.create(from_user=self.user, to_user=self.other)
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": self.other.firebase_uid},
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_send_friend_request_reverse_pending_exists(self):
        FriendRequest.objects.create(from_user=self.other, to_user=self.user)
        response = self.client.post(
            reverse("friend-request-send-friend-request"),
            {"to_user_firebase_uid": self.other.firebase_uid},
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class FriendRequestAcceptRejectTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.sender = create_test_user("uid-sender", "sender", "sender@example.com")
        self.receiver = create_test_user("uid-receiver", "receiver", "receiver@example.com")
        self.request_obj = FriendRequest.objects.create(
            from_user=self.sender, to_user=self.receiver
        )

    def test_accept_friend_request(self):
        self.client.force_authenticate(user=self.receiver)
        response = self.client.post(
            reverse("friend-request-accept-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.request_obj.refresh_from_db()
        self.assertEqual(self.request_obj.status, FriendRequest.STATUS_ACCEPTED)
        self.assertTrue(self.receiver.friends.filter(firebase_uid=self.sender.firebase_uid).exists())

    def test_accept_friend_request_not_recipient(self):
        self.client.force_authenticate(user=self.sender)
        response = self.client.post(
            reverse("friend-request-accept-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_reject_friend_request(self):
        self.client.force_authenticate(user=self.receiver)
        response = self.client.post(
            reverse("friend-request-reject-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.request_obj.refresh_from_db()
        self.assertEqual(self.request_obj.status, FriendRequest.STATUS_REJECTED)

    def test_accept_already_accepted(self):
        self.request_obj.status = FriendRequest.STATUS_ACCEPTED
        self.request_obj.save()
        self.client.force_authenticate(user=self.receiver)
        response = self.client.post(
            reverse("friend-request-accept-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_reject_already_rejected(self):
        self.request_obj.status = FriendRequest.STATUS_REJECTED
        self.request_obj.save()
        self.client.force_authenticate(user=self.receiver)
        response = self.client.post(
            reverse("friend-request-reject-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class FriendRequestCancelTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.sender = create_test_user("uid-cancel-s", "cancelsender", "cs@example.com")
        self.receiver = create_test_user("uid-cancel-r", "cancelreceiver", "cr@example.com")
        self.request_obj = FriendRequest.objects.create(
            from_user=self.sender, to_user=self.receiver
        )

    def test_cancel_friend_request(self):
        self.client.force_authenticate(user=self.sender)
        response = self.client.delete(
            reverse("friend-request-cancel-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(FriendRequest.objects.filter(pk=self.request_obj.pk).exists())

    def test_cancel_not_sender(self):
        self.client.force_authenticate(user=self.receiver)
        response = self.client.delete(
            reverse("friend-request-cancel-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_cancel_already_accepted(self):
        self.request_obj.status = FriendRequest.STATUS_ACCEPTED
        self.request_obj.save()
        self.client.force_authenticate(user=self.sender)
        response = self.client.delete(
            reverse("friend-request-cancel-friend-request", kwargs={"pk": self.request_obj.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class FriendRequestListTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user_a = create_test_user("uid-list-a", "lista", "la@example.com")
        self.user_b = create_test_user("uid-list-b", "listb", "lb@example.com")
        self.user_c = create_test_user("uid-list-c", "listc", "lc@example.com")
        FriendRequest.objects.create(from_user=self.user_b, to_user=self.user_a)
        FriendRequest.objects.create(from_user=self.user_a, to_user=self.user_c)

    def test_received_requests(self):
        self.client.force_authenticate(user=self.user_a)
        response = self.client.get(reverse("friend-request-received-requests"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

    def test_sent_requests(self):
        self.client.force_authenticate(user=self.user_a)
        response = self.client.get(reverse("friend-request-sent-requests"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
