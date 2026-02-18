import uuid
from django.test import TestCase
from django.urls import reverse
from rest_framework import status
from rest_framework.test import APIClient
from django_app.models import (
    User,
    Group,
    Membership,
    GroupChat,
    Message,
    Category,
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

class CategoryViewSetTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category1, _ = Category.objects.get_or_create(name="Technology")
        self.category2, _ = Category.objects.get_or_create(name="Science")

    def test_list_categories_unauthenticated(self):
        response = self.client.get(reverse("category-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 2)

    def test_list_categories_authenticated(self):
        user = create_test_user("test-uid", "testuser", "test@test.com")
        self.client.force_authenticate(user=user)
        response = self.client.get(reverse("category-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertGreaterEqual(len(response.data), 2)

    def test_retrieve_category(self):
        response = self.client.get(
            reverse("category-detail", kwargs={"pk": self.category1.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["name"], "Technology")

    def test_create_category_not_allowed(self):
        user = create_test_user("test-uid", "testuser", "test@test.com")
        self.client.force_authenticate(user=user)
        response = self.client.post(
            reverse("category-list"), {"name": "New Category"}
        )
        self.assertEqual(response.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)

    def test_update_category_not_allowed(self):
        user = create_test_user("test-uid", "testuser", "test@test.com")
        self.client.force_authenticate(user=user)
        response = self.client.put(
            reverse("category-detail", kwargs={"pk": self.category1.pk}),
            {"name": "Updated"},
        )
        self.assertEqual(response.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)

    def test_delete_category_not_allowed(self):
        user = create_test_user("test-uid", "testuser", "test@test.com")
        self.client.force_authenticate(user=user)
        response = self.client.delete(
            reverse("category-detail", kwargs={"pk": self.category1.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_405_METHOD_NOT_ALLOWED)

    def test_category_data_fields(self):
        response = self.client.get(
            reverse("category-detail", kwargs={"pk": self.category1.pk})
        )
        self.assertIn("id", response.data)
        self.assertIn("name", response.data)
        self.assertIn("description", response.data)
        self.assertIn("created_at", response.data)

class GroupViewSetTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category, _ = Category.objects.get_or_create(name="Study")

        self.leader = create_test_user("leader-uid", "leader", "leader@test.com")
        self.member = create_test_user("member-uid", "member", "member@test.com")
        self.non_member = create_test_user(
            "nonmember-uid", "nonmember", "nonmember@test.com"
        )

        self.group = Group.objects.create(
            name="Test Group",
            type=Group.TYPE_REGULAR,
            leader=self.leader,
            member_limit=5,
        )
        self.group.categories.add(self.category)

        Membership.objects.create(
            user=self.leader, group=self.group, role=Membership.ROLE_LEADER
        )
        Membership.objects.create(
            user=self.member, group=self.group, role=Membership.ROLE_MEMBER
        )

    def test_list_groups_unauthenticated(self):
        response = self.client.get(reverse("groups-list"))
        self.assertIn(
            response.status_code,
            [status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN],
        )

    def test_list_all_groups(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(reverse("groups-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIsInstance(response.data, list)

    def test_list_user_groups(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.get(reverse("groups-list"), {"user_groups": "true"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)
        self.assertEqual(response.data[0]["name"], "Test Group")

    def test_list_user_groups_non_member(self):
        self.client.force_authenticate(user=self.non_member)
        response = self.client.get(reverse("groups-list"), {"user_groups": "true"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 0)

    def test_retrieve_group(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(
            reverse("groups-detail", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["name"], "Test Group")

    def test_create_group(self):
        self.client.force_authenticate(user=self.leader)
        payload = {
            "name": "New Group",
            "type": Group.TYPE_ACADEMIC,
            "category_ids": [self.category.id],
            "member_limit": 10,
        }
        response = self.client.post(reverse("groups-list"), payload, format="json")
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["name"], "New Group")

    def test_create_group_creates_membership_and_chat(self):
        self.client.force_authenticate(user=self.leader)
        payload = {
            "name": "Auto Group",
            "type": Group.TYPE_REGULAR,
            "member_limit": 5,
        }
        response = self.client.post(reverse("groups-list"), payload, format="json")
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        group = Group.objects.get(name="Auto Group")
        self.assertTrue(
            Membership.objects.filter(
                user=self.leader, group=group, role=Membership.ROLE_LEADER
            ).exists()
        )
        self.assertTrue(GroupChat.objects.filter(group=group).exists())

    def test_update_group(self):
        self.client.force_authenticate(user=self.leader)
        payload = {
            "name": "Updated Group",
            "type": Group.TYPE_REGULAR,
            "category_ids": [self.category.id],
            "member_limit": 5,
        }
        response = self.client.put(
            reverse("groups-detail", kwargs={"pk": self.group.pk}),
            payload,
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["name"], "Updated Group")

    def test_delete_group(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.delete(
            reverse("groups-detail", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Group.objects.filter(pk=self.group.pk).exists())

    def test_group_serializer_returns_members(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(
            reverse("groups-detail", kwargs={"pk": self.group.pk})
        )
        self.assertIn("members", response.data)
        self.assertEqual(len(response.data["members"]), 2)
        self.assertIn("member_count", response.data)
        self.assertEqual(response.data["member_count"], 2)

    def test_discover_groups(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(
            name="Discoverable Group",
            type=Group.TYPE_REGULAR,
            leader=self.leader,
        )
        response = self.client.get(reverse("groups-discover"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Discoverable Group", names)

    def test_discover_groups_excludes_academic(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(
            name="Academic Group",
            type=Group.TYPE_ACADEMIC,
            leader=self.leader,
        )
        response = self.client.get(reverse("groups-discover"))
        names = [g["name"] for g in response.data]
        self.assertNotIn("Academic Group", names)

    def test_discover_groups_search(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(
            name="Unique Search Name",
            type=Group.TYPE_REGULAR,
            leader=self.leader,
        )
        response = self.client.get(
            reverse("groups-discover"), {"search": "Unique Search"}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 1)

    def test_discover_groups_by_category(self):
        self.client.force_authenticate(user=self.non_member)
        cat, _ = Category.objects.get_or_create(name="FilterCat")
        g = Group.objects.create(
            name="Filtered Group", type=Group.TYPE_REGULAR, leader=self.leader
        )
        g.categories.add(cat)
        response = self.client.get(
            reverse("groups-discover"), {"categories": str(cat.id)}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Filtered Group", names)

<<<<<<< HEAD
=======
    def test_discover_groups_filter_by_regular_type(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(name="Regular Group", type=Group.TYPE_REGULAR, leader=self.leader)
        Group.objects.create(name="Club Group", type=Group.TYPE_CLUB_SOCIETY, leader=self.leader)
        response = self.client.get(reverse("groups-discover"), {"type": "regular"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Regular Group", names)
        self.assertNotIn("Club Group", names)

    def test_discover_groups_filter_by_club_society_type(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(name="Regular Group 2", type=Group.TYPE_REGULAR, leader=self.leader)
        Group.objects.create(name="Club Group 2", type=Group.TYPE_CLUB_SOCIETY, leader=self.leader)
        response = self.client.get(reverse("groups-discover"), {"type": "club_society"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertIn("Club Group 2", names)
        self.assertNotIn("Regular Group 2", names)

    def test_discover_groups_type_filter_ignores_academic(self):
        self.client.force_authenticate(user=self.non_member)
        Group.objects.create(name="Academic Sneaky", type=Group.TYPE_ACADEMIC, leader=self.leader)
        response = self.client.get(reverse("groups-discover"), {"type": "academic"})
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        names = [g["name"] for g in response.data]
        self.assertNotIn("Academic Sneaky", names)

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
class GroupMemberManagementTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category, _ = Category.objects.get_or_create(name="Study")

        self.leader = create_test_user("leader-uid", "leader", "leader@test.com")
        self.member = create_test_user("member-uid", "member", "member@test.com")
        self.new_user = create_test_user("new-uid", "newuser", "new@test.com")

        self.group = Group.objects.create(
            name="Test Group",
            type=Group.TYPE_REGULAR,
            leader=self.leader,
            member_limit=3,
        )
        self.group.categories.add(self.category)

        Membership.objects.create(
            user=self.leader, group=self.group, role=Membership.ROLE_LEADER
        )
        Membership.objects.create(
            user=self.member, group=self.group, role=Membership.ROLE_MEMBER
        )

    def test_add_member_as_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertTrue(
            Membership.objects.filter(user=self.new_user, group=self.group).exists()
        )

    def test_add_member_as_non_leader(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_add_member_without_user_id(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "user_id is required")

    def test_add_nonexistent_user(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": "nonexistent-uid"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(response.data["error"], "User not found")

    def test_add_existing_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "User is already a member")

    def test_add_member_to_full_group(self):
        third_user = create_test_user("third-uid", "third", "third@test.com")
        Membership.objects.create(
            user=third_user, group=self.group, role=Membership.ROLE_MEMBER
        )
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "Group full")

    def test_remove_member_as_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(
            Membership.objects.filter(user=self.member, group=self.group).exists()
        )

    def test_remove_member_as_non_leader(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_remove_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.leader.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "Cannot remove leader")

    def test_remove_nonexistent_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": "nonexistent-uid"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(response.data["error"], "Member not found")

    def test_remove_member_without_user_id(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "user_id is required")

    def test_transfer_leadership(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.group.refresh_from_db()
        self.assertEqual(self.group.leader, self.member)
        new_membership = Membership.objects.get(user=self.member, group=self.group)
        self.assertEqual(new_membership.role, Membership.ROLE_LEADER)
        old_membership = Membership.objects.get(user=self.leader, group=self.group)
        self.assertEqual(old_membership.role, Membership.ROLE_MEMBER)

    def test_transfer_leadership_to_non_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_transfer_leadership_as_non_leader(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_leave_group_as_member(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("groups-leave-group", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(
            Membership.objects.filter(user=self.member, group=self.group).exists()
        )

    def test_leave_group_as_leader_promotes_new_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-leave-group", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.group.refresh_from_db()
        self.assertEqual(self.group.leader, self.member)

    def test_leave_group_last_member_dissolves_group(self):
        Membership.objects.filter(user=self.member, group=self.group).delete()
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-leave-group", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertFalse(Group.objects.filter(pk=self.group.pk).exists())

    def test_leave_group_not_a_member(self):
        self.client.force_authenticate(user=self.new_user)
        response = self.client.post(
            reverse("groups-leave-group", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)

class GroupChatEndpointTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.leader = create_test_user("leader-uid", "leader", "leader@test.com")
        self.member = create_test_user("member-uid", "member", "member@test.com")
        self.group = Group.objects.create(
            name="Chat Group",
            type=Group.TYPE_REGULAR,
            leader=self.leader,
            member_limit=10,
        )
        Membership.objects.create(
            user=self.leader, group=self.group, role=Membership.ROLE_LEADER
        )
        Membership.objects.create(
            user=self.member, group=self.group, role=Membership.ROLE_MEMBER
        )

    def test_get_chat_auto_creates(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(
            reverse("groups-get-chat", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertTrue(GroupChat.objects.filter(group=self.group).exists())

    def test_get_chat_messages_empty(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.get(
            reverse("groups-get-chat-messages", kwargs={"pk": self.group.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["messages"]), 0)
        self.assertFalse(response.data["has_more"])

    def test_send_chat_message(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-send-chat-message", kwargs={"pk": self.group.pk}),
            {"content": "Hello everyone!"},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["content"], "Hello everyone!")

    def test_send_empty_message_fails(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-send-chat-message", kwargs={"pk": self.group.pk}),
            {"content": ""},
            format="json",
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)

    def test_get_chat_messages_with_pagination(self):
        self.client.force_authenticate(user=self.leader)
        chat = GroupChat.objects.create(group=self.group)
        for i in range(5):
            Message.objects.create(
                chat=chat, sender=self.leader, content=f"Message {i}"
            )
        response = self.client.get(
            reverse("groups-get-chat-messages", kwargs={"pk": self.group.pk}),
            {"limit": 2, "offset": 0},
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data["messages"]), 2)
        self.assertTrue(response.data["has_more"])

class MessageViewSetTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.user1 = create_test_user("user1-uid", "user1", "user1@test.com")
        self.user2 = create_test_user("user2-uid", "user2", "user2@test.com")
        self.non_member = create_test_user(
            "nonmember-uid", "nonmember", "nonmember@test.com"
        )
        self.group = Group.objects.create(
            name="Test Group",
            type=Group.TYPE_REGULAR,
            leader=self.user1,
            member_limit=5,
        )
        Membership.objects.create(
            user=self.user1, group=self.group, role=Membership.ROLE_LEADER
        )
        Membership.objects.create(
            user=self.user2, group=self.group, role=Membership.ROLE_MEMBER
        )
        self.chat = GroupChat.objects.create(group=self.group)
        self.message1 = Message.objects.create(
            chat=self.chat, sender=self.user1, content="Hello"
        )
        self.message2 = Message.objects.create(
            chat=self.chat, sender=self.user2, content="Hi there"
        )

    def test_list_messages_authenticated_member(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 2)

    def test_list_messages_unauthenticated(self):
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertIn(
            response.status_code,
            [status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN],
        )

    def test_list_messages_non_member(self):
        self.client.force_authenticate(user=self.non_member)
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 0)

    def test_create_message(self):
        self.client.force_authenticate(user=self.user1)
        payload = {"chat": self.chat.id, "content": "New message"}
        response = self.client.post(
            reverse("messages-list"), payload, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["content"], "New message")

    def test_retrieve_message(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(
            reverse("messages-detail", kwargs={"pk": self.message1.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["content"], "Hello")

    def test_delete_message(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.delete(
            reverse("messages-detail", kwargs={"pk": self.message1.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_204_NO_CONTENT)
        self.assertFalse(Message.objects.filter(pk=self.message1.pk).exists())

    def test_list_messages_without_chat_param(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(reverse("messages-list"))
        self.assertEqual(response.status_code, status.HTTP_200_OK)