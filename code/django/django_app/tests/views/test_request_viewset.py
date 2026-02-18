import uuid
from django.test import TestCase
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient
from django_app.models import (
    User,
    Group,
    Membership,
    GroupJoinRequest,
    GroupInvitation,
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


class GroupJoinRequestCreateTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("uid-jr-l", "jrleader", "jrl@example.com")
        self.requester = create_test_user("uid-jr-r", "jrrequester", "jrr@example.com")
        self.group = Group.objects.create(name="JR Group", leader=self.leader, member_limit=3)
        Membership.objects.create(user=self.leader, group=self.group, role=Membership.ROLE_LEADER)

    def test_create_join_request(self):
        self.client.force_authenticate(user=self.requester)
        response = self.client.post(
            reverse("group-join-request-list"),
            {"group": self.group.pk, "message": "Let me in!"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(
            GroupJoinRequest.objects.filter(user=self.requester, group=self.group).exists()
        )

    def test_create_join_request_already_member(self):
        Membership.objects.create(user=self.requester, group=self.group, role=Membership.ROLE_MEMBER)
        self.client.force_authenticate(user=self.requester)
        response = self.client.post(
            reverse("group-join-request-list"),
            {"group": self.group.pk},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_create_join_request_group_full(self):
        m1 = create_test_user("uid-jr-m1", "jrm1", "jrm1@example.com")
        m2 = create_test_user("uid-jr-m2", "jrm2", "jrm2@example.com")
        Membership.objects.create(user=m1, group=self.group, role=Membership.ROLE_MEMBER)
        Membership.objects.create(user=m2, group=self.group, role=Membership.ROLE_MEMBER)

        self.client.force_authenticate(user=self.requester)
        response = self.client.post(
            reverse("group-join-request-list"),
            {"group": self.group.pk},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_create_duplicate_pending_request(self):
        GroupJoinRequest.objects.create(user=self.requester, group=self.group)
        self.client.force_authenticate(user=self.requester)
        response = self.client.post(
            reverse("group-join-request-list"),
            {"group": self.group.pk},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class GroupJoinRequestApproveRejectTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("uid-ar-l", "arleader", "arl@example.com")
        self.requester = create_test_user("uid-ar-r", "arrequester", "arr@example.com")
        self.other = create_test_user("uid-ar-o", "arother", "aro@example.com")
        self.group = Group.objects.create(name="AR Group", leader=self.leader, member_limit=10)
        Membership.objects.create(user=self.leader, group=self.group, role=Membership.ROLE_LEADER)
        self.join_request = GroupJoinRequest.objects.create(
            user=self.requester, group=self.group, message="Please!"
        )

    def test_approve_join_request(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("group-join-request-approve-request", kwargs={"pk": self.join_request.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.join_request.refresh_from_db()
        self.assertEqual(self.join_request.status, GroupJoinRequest.STATUS_APPROVED)
        self.assertTrue(
            Membership.objects.filter(user=self.requester, group=self.group).exists()
        )

    def test_approve_not_leader(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.post(
            reverse("group-join-request-approve-request", kwargs={"pk": self.join_request.pk})
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_404_NOT_FOUND])

    def test_approve_already_processed(self):
        self.join_request.status = GroupJoinRequest.STATUS_APPROVED
        self.join_request.save()
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("group-join-request-approve-request", kwargs={"pk": self.join_request.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_reject_join_request(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("group-join-request-reject-request", kwargs={"pk": self.join_request.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.join_request.refresh_from_db()
        self.assertEqual(self.join_request.status, GroupJoinRequest.STATUS_REJECTED)

    def test_reject_not_leader(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.post(
            reverse("group-join-request-reject-request", kwargs={"pk": self.join_request.pk})
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_404_NOT_FOUND])


class GroupJoinRequestListTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("uid-jrl-l", "jrlleader", "jrll@example.com")
        self.requester = create_test_user("uid-jrl-r", "jrlrequester", "jrlr@example.com")
        self.group = Group.objects.create(name="JRL Group", leader=self.leader, member_limit=10)
        Membership.objects.create(user=self.leader, group=self.group, role=Membership.ROLE_LEADER)
        GroupJoinRequest.objects.create(user=self.requester, group=self.group)

    def test_leader_can_see_requests(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(reverse("group-join-request-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 1)

    def test_requester_can_see_own_requests(self):
        self.client.force_authenticate(user=self.requester)
        response = self.client.get(reverse("group-join-request-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 1)

    def test_filter_by_group_id(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(
            reverse("group-join-request-list"), {"group_id": self.group.pk}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)


class GroupInvitationCreateTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.inviter = create_test_user("uid-inv-i", "inviter", "inv@example.com")
        self.invitee = create_test_user("uid-inv-e", "invitee", "inve@example.com")
        self.outsider = create_test_user("uid-inv-o", "invoutsider", "invo@example.com")
        self.group = Group.objects.create(name="Inv Group", leader=self.inviter, member_limit=5)
        Membership.objects.create(user=self.inviter, group=self.group, role=Membership.ROLE_LEADER)

    def test_create_invitation(self):
        self.client.force_authenticate(user=self.inviter)
        response = self.client.post(
            reverse("group-invitation-list"),
            {"to_user": self.invitee.firebase_uid, "group": self.group.pk, "message": "Join us!"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)

    def test_outsider_cannot_invite(self):
        self.client.force_authenticate(user=self.outsider)
        response = self.client.post(
            reverse("group-invitation-list"),
            {"to_user": self.invitee.firebase_uid, "group": self.group.pk},
            format="json",
        )
        self.assertIn(response.status_code, [status.HTTP_403_FORBIDDEN, status.HTTP_500_INTERNAL_SERVER_ERROR])


class GroupInvitationAcceptRejectTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.inviter = create_test_user("uid-iar-i", "iarinviter", "iari@example.com")
        self.invitee = create_test_user("uid-iar-e", "iarinvitee", "iare@example.com")
        self.other = create_test_user("uid-iar-o", "iarother", "iaro@example.com")
        self.group = Group.objects.create(name="IAR Group", leader=self.inviter, member_limit=5)
        Membership.objects.create(user=self.inviter, group=self.group, role=Membership.ROLE_LEADER)
        self.invitation = GroupInvitation.objects.create(
            from_user=self.inviter, to_user=self.invitee, group=self.group
        )

    def test_accept_invitation(self):
        self.client.force_authenticate(user=self.invitee)
        response = self.client.post(
            reverse("group-invitation-accept-invitation", kwargs={"pk": self.invitation.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.invitation.refresh_from_db()
        self.assertEqual(self.invitation.status, GroupInvitation.STATUS_ACCEPTED)
        self.assertTrue(
            Membership.objects.filter(user=self.invitee, group=self.group).exists()
        )

    def test_accept_invitation_not_recipient(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.post(
            reverse("group-invitation-accept-invitation", kwargs={"pk": self.invitation.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_reject_invitation(self):
        self.client.force_authenticate(user=self.invitee)
        response = self.client.post(
            reverse("group-invitation-reject-invitation", kwargs={"pk": self.invitation.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.invitation.refresh_from_db()
        self.assertEqual(self.invitation.status, GroupInvitation.STATUS_REJECTED)

    def test_reject_invitation_not_recipient(self):
        self.client.force_authenticate(user=self.other)
        response = self.client.post(
            reverse("group-invitation-reject-invitation", kwargs={"pk": self.invitation.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

    def test_accept_invitation_group_full(self):
        for i in range(4):
            u = create_test_user(f"uid-full-{i}", f"fulluser{i}", f"full{i}@example.com")
            Membership.objects.create(user=u, group=self.group, role=Membership.ROLE_MEMBER)

        self.client.force_authenticate(user=self.invitee)
        response = self.client.post(
            reverse("group-invitation-accept-invitation", kwargs={"pk": self.invitation.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class GroupInvitationListTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.inviter = create_test_user("uid-il-i", "ilinviter", "ili@example.com")
        self.invitee = create_test_user("uid-il-e", "ilinvitee", "ile@example.com")
        self.group = Group.objects.create(name="IL Group", leader=self.inviter, member_limit=5)
        Membership.objects.create(user=self.inviter, group=self.group, role=Membership.ROLE_LEADER)
        GroupInvitation.objects.create(
            from_user=self.inviter, to_user=self.invitee, group=self.group
        )

    def test_list_received_invitations(self):
        self.client.force_authenticate(user=self.invitee)
        response = self.client.get(reverse("group-invitation-list"), {"type": "received"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

    def test_list_sent_invitations(self):
        self.client.force_authenticate(user=self.inviter)
        response = self.client.get(reverse("group-invitation-list"), {"type": "sent"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
