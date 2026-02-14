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
    AcademicProfile,
    StudyProfile,
    GroupRoleProfile,
    Availability,
)

def create_test_user(firebase_uid, username, email):
    academic_profile = AcademicProfile.objects.create(
        moodle_id=uuid.uuid4().int % 100000,
        degree="Computer Science",
        year=1
    )
    
    availability = Availability.objects.create()
    study_profile = StudyProfile.objects.create(
        style=StudyProfile.StudyStyle.SOLO,
        focus=0.5,
        collaboration=0.5,
        urgency=0.5,
        availability=availability
    )
    
    group_role_profile = GroupRoleProfile.objects.create(
        leadership=5,
        collaboration=5,
        creativity=5,
        reliability=5
    )
    
    return User.objects.create(
        firebase_uid=firebase_uid,
        username=username,
        email=email,
        academic_profile=academic_profile,
        study_profile=study_profile,
        group_role_profile=group_role_profile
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
            member_limit=5
        )
        self.group.categories.add(self.category)
        
        Membership.objects.create(
            user=self.leader,
            group=self.group,
            role=Membership.ROLE_LEADER
        )
        
        Membership.objects.create(
            user=self.member,
            group=self.group,
            role=Membership.ROLE_MEMBER
        )

    def test_list_groups_unauthenticated(self):
        response = self.client.get(reverse("groups-list"))
        self.assertIn(response.status_code, [status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN])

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
            "leader_id": self.leader.firebase_uid,
            "category_ids": [self.category.id],
            "member_limit": 10
        }
        response = self.client.post(reverse("groups-list"), payload, format="json")
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["name"], "New Group")

    def test_update_group(self):
        self.client.force_authenticate(user=self.leader)
        payload = {
            "name": "Updated Group",
            "type": Group.TYPE_REGULAR,
            "leader_id": self.leader.firebase_uid,
            "category_ids": [self.category.id],
            "member_limit": 5
        }
        response = self.client.put(
            reverse("groups-detail", kwargs={"pk": self.group.pk}),
            payload,
            format="json"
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
            member_limit=3
        )
        self.group.categories.add(self.category)
        
        Membership.objects.create(
            user=self.leader,
            group=self.group,
            role=Membership.ROLE_LEADER
        )
        
        Membership.objects.create(
            user=self.member,
            group=self.group,
            role=Membership.ROLE_MEMBER
        )

    def test_add_member_as_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json"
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
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_add_member_without_user_id(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "user_id is required")

    def test_add_nonexistent_user(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": "nonexistent-uid"},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(response.data["error"], "User not found")

    def test_add_existing_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "User is already a member")

    def test_add_member_to_full_group(self):
        third_user = create_test_user("third-uid", "third", "third@test.com")
        Membership.objects.create(
            user=third_user,
            group=self.group,
            role=Membership.ROLE_MEMBER
        )
        
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-add-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "Group full")

    def test_remove_member_as_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json"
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
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_remove_leader(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": self.leader.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "Cannot remove leader")

    def test_remove_nonexistent_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {"user_id": "nonexistent-uid"},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_404_NOT_FOUND)
        self.assertEqual(response.data["error"], "Member not found")

    def test_remove_member_without_user_id(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-remove-member", kwargs={"pk": self.group.pk}),
            {},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(response.data["error"], "user_id is required")

    def test_transfer_leadership(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.member.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        
        self.group.refresh_from_db()
        self.assertEqual(self.group.leader, self.member)
        
        new_leader_membership = Membership.objects.get(
            user=self.member, group=self.group
        )
        self.assertEqual(new_leader_membership.role, Membership.ROLE_LEADER)
        
        old_leader_membership = Membership.objects.get(
            user=self.leader, group=self.group
        )
        self.assertEqual(old_leader_membership.role, Membership.ROLE_MEMBER)

    def test_transfer_leadership_to_non_member(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)
        self.assertEqual(
            response.data["error"], "New leader must be a group member"
        )

    def test_transfer_leadership_as_non_leader(self):
        self.client.force_authenticate(user=self.member)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": self.new_user.firebase_uid},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_403_FORBIDDEN)

    def test_transfer_leadership_to_nonexistent_user(self):
        self.client.force_authenticate(user=self.leader)
        response = self.client.post(
            reverse("groups-transfer-leadership", kwargs={"pk": self.group.pk}),
            {"user_id": "nonexistent-uid"},
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_400_BAD_REQUEST)


class MessageViewSetTests(TestCase):
    def setUp(self):
        self.client = APIClient()
        self.category, _ = Category.objects.get_or_create(name="Study")
        
        self.user1 = create_test_user("user1-uid", "user1", "user1@test.com")
        self.user2 = create_test_user("user2-uid", "user2", "user2@test.com")
        self.non_member = create_test_user(
            "nonmember-uid", "nonmember", "nonmember@test.com"
        )
        
        self.group = Group.objects.create(
            name="Test Group",
            type=Group.TYPE_REGULAR,
            leader=self.user1,
            member_limit=5
        )
        self.group.categories.add(self.category)
        
        Membership.objects.create(
            user=self.user1,
            group=self.group,
            role=Membership.ROLE_LEADER
        )
        
        Membership.objects.create(
            user=self.user2,
            group=self.group,
            role=Membership.ROLE_MEMBER
        )
        
        self.chat = GroupChat.objects.create(group=self.group)
        
        self.message1 = Message.objects.create(
            chat=self.chat,
            sender=self.user1,
            content="Hello"
        )
        
        self.message2 = Message.objects.create(
            chat=self.chat,
            sender=self.user2,
            content="Hi there"
        )

    def test_list_messages_authenticated_member(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertIsInstance(response.data, list)
        self.assertEqual(len(response.data), 2)

    def test_list_messages_unauthenticated(self):
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertIn(response.status_code, [status.HTTP_401_UNAUTHORIZED, status.HTTP_403_FORBIDDEN])

    def test_list_messages_non_member(self):
        self.client.force_authenticate(user=self.non_member)
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(len(response.data), 0)

    def test_list_messages_ordered_by_created_at(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(
            reverse("messages-list"), {"chat": self.chat.id}
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        messages = response.data
        self.assertEqual(messages[0]["content"], "Hello")
        self.assertEqual(messages[1]["content"], "Hi there")

    def test_create_message(self):
        self.client.force_authenticate(user=self.user1)
        payload = {
            "chat": self.chat.id,
            "content": "New message"
        }
        response = self.client.post(
            reverse("messages-list"), payload, format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_201_CREATED)
        self.assertEqual(response.data["content"], "New message")
        self.assertEqual(response.data["sender"], self.user1.id)

    def test_retrieve_message(self):
        self.client.force_authenticate(user=self.user1)
        response = self.client.get(
            reverse("messages-detail", kwargs={"pk": self.message1.pk})
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["content"], "Hello")

    def test_update_message(self):
        self.client.force_authenticate(user=self.user1)
        payload = {
            "chat": self.chat.id,
            "content": "Updated message"
        }
        response = self.client.put(
            reverse("messages-detail", kwargs={"pk": self.message1.pk}),
            payload,
            format="json"
        )
        self.assertEqual(response.status_code, status.HTTP_200_OK)
        self.assertEqual(response.data["content"], "Updated message")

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