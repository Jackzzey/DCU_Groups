import uuid
from unittest.mock import patch, MagicMock
from django.test import TestCase
from django_app.models import (
    User,
    Group,
    Membership,
    GroupChat,
    Grouping,
    GroupingSettings,
    StudyProfile,
    GroupRoleProfile,
    Availability,
)
from django_app.services.group_assignment_service import (
    auto_generate_django_groups,
    find_best_group_for_user,
    assign_user_to_group,
    push_grouping_to_moodle,
    sync_moodle_members_to_groups,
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


class AutoGenerateGroupsTests(TestCase):
    def test_generates_groups_successfully(self):
        grouping = Grouping.objects.create(assignment_id=100)
        GroupingSettings.objects.create(grouping=grouping, max_group_size=4)

        result = auto_generate_django_groups(grouping.id, course_id=1)
        self.assertTrue(result["success"])
        self.assertEqual(result["groups_created"], 10)
        self.assertEqual(grouping.groups.count(), 10)

    def test_returns_early_if_groups_exist(self):
        grouping = Grouping.objects.create(assignment_id=101)
        GroupingSettings.objects.create(grouping=grouping, max_group_size=4)
        group = Group.objects.create(name="Existing", type=Group.TYPE_ACADEMIC)
        grouping.groups.add(group)

        result = auto_generate_django_groups(grouping.id, course_id=1)
        self.assertTrue(result["success"])
        self.assertEqual(result["groups_created"], 0)

    def test_returns_error_if_no_settings(self):
        grouping = Grouping.objects.create(assignment_id=102)
        result = auto_generate_django_groups(grouping.id, course_id=1)
        self.assertFalse(result["success"])
        self.assertIn("settings", result["error"].lower())

    def test_returns_error_if_grouping_not_found(self):
        result = auto_generate_django_groups(99999, course_id=1)
        self.assertFalse(result["success"])
        self.assertIn("not found", result["error"].lower())

    def test_creates_group_chats(self):
        grouping = Grouping.objects.create(assignment_id=103)
        GroupingSettings.objects.create(grouping=grouping, max_group_size=4)
        auto_generate_django_groups(grouping.id, course_id=1)
        for group in grouping.groups.all():
            self.assertTrue(GroupChat.objects.filter(group=group).exists())


class FindBestGroupTests(TestCase):
    def setUp(self):
        self.grouping = Grouping.objects.create(assignment_id=200)
        self.settings = GroupingSettings.objects.create(
            grouping=self.grouping, max_group_size=3
        )
        self.group_a = Group.objects.create(name="Group A", type=Group.TYPE_ACADEMIC, member_limit=3)
        self.group_b = Group.objects.create(name="Group B", type=Group.TYPE_ACADEMIC, member_limit=3)
        self.grouping.groups.add(self.group_a, self.group_b)

        self.user = create_test_user("uid-fbg", "fbguser", "fbg@example.com")
        self.filler = create_test_user("uid-fill", "filler", "fill@example.com")
        Membership.objects.create(user=self.filler, group=self.group_a, role=Membership.ROLE_MEMBER)

    def test_find_group_fill_gaps(self):
        result = find_best_group_for_user(self.user.firebase_uid, self.grouping.id)
        self.assertTrue(result["success"])
        self.assertEqual(result["group_id"], self.group_a.id)

    def test_find_group_overflow(self):
        self.settings.late_joiner_policy = GroupingSettings.LateJoinerChoices.OVERFLOW
        self.settings.save()
        result = find_best_group_for_user(self.user.firebase_uid, self.grouping.id)
        self.assertTrue(result["success"])
        self.assertEqual(result["group_id"], self.group_b.id)

    def test_find_group_no_capacity(self):
        for i in range(2):
            u = create_test_user(f"uid-nc-{i}", f"nc{i}", f"nc{i}@example.com")
            Membership.objects.create(user=u, group=self.group_a, role=Membership.ROLE_MEMBER)
        for i in range(3):
            u = create_test_user(f"uid-ncb-{i}", f"ncb{i}", f"ncb{i}@example.com")
            Membership.objects.create(user=u, group=self.group_b, role=Membership.ROLE_MEMBER)

        result = find_best_group_for_user(self.user.firebase_uid, self.grouping.id)
        self.assertFalse(result["success"])

    def test_find_group_exclude(self):
        result = find_best_group_for_user(
            self.user.firebase_uid, self.grouping.id, exclude_group_id=self.group_a.id
        )
        self.assertTrue(result["success"])
        self.assertEqual(result["group_id"], self.group_b.id)

    def test_find_group_grouping_not_found(self):
        result = find_best_group_for_user(self.user.firebase_uid, 99999)
        self.assertFalse(result["success"])

    def test_find_group_random_algorithm(self):
        result = find_best_group_for_user(
            self.user.firebase_uid, self.grouping.id, algorithm="random"
        )
        self.assertTrue(result["success"])
        self.assertIn(result["group_id"], [self.group_a.id, self.group_b.id])


class AssignUserToGroupTests(TestCase):
    def setUp(self):
        self.grouping = Grouping.objects.create(assignment_id=300)
        self.settings = GroupingSettings.objects.create(
            grouping=self.grouping, max_group_size=3
        )
        self.group = Group.objects.create(name="Assign Group", type=Group.TYPE_ACADEMIC, member_limit=3)
        self.grouping.groups.add(self.group)
        self.user = create_test_user("uid-asg", "asguser", "asg@example.com")

    def test_assign_user_success(self):
        result = assign_user_to_group(self.user, self.group, self.grouping)
        self.assertTrue(result["success"])
        self.assertTrue(Membership.objects.filter(user=self.user, group=self.group).exists())

    def test_assign_user_already_in_group(self):
        Membership.objects.create(user=self.user, group=self.group, role=Membership.ROLE_MEMBER)
        result = assign_user_to_group(self.user, self.group, self.grouping)
        self.assertFalse(result["success"])
        self.assertIn("already", result["error"].lower())

    def test_assign_user_group_full(self):
        for i in range(3):
            u = create_test_user(f"uid-asgf-{i}", f"asgf{i}", f"asgf{i}@example.com")
            Membership.objects.create(user=u, group=self.group, role=Membership.ROLE_MEMBER)

        result = assign_user_to_group(self.user, self.group, self.grouping)
        self.assertFalse(result["success"])
        self.assertIn("full", result["error"].lower())

    def test_assign_user_remove_existing(self):
        other_group = Group.objects.create(name="Other Group", type=Group.TYPE_ACADEMIC, member_limit=3)
        self.grouping.groups.add(other_group)
        Membership.objects.create(user=self.user, group=other_group, role=Membership.ROLE_MEMBER)

        result = assign_user_to_group(self.user, self.group, self.grouping, remove_existing=True)
        self.assertTrue(result["success"])
        self.assertFalse(Membership.objects.filter(user=self.user, group=other_group).exists())
        self.assertTrue(Membership.objects.filter(user=self.user, group=self.group).exists())

    def test_assign_user_existing_without_remove(self):
        other_group = Group.objects.create(name="Other Group 2", type=Group.TYPE_ACADEMIC, member_limit=3)
        self.grouping.groups.add(other_group)
        Membership.objects.create(user=self.user, group=other_group, role=Membership.ROLE_MEMBER)

        result = assign_user_to_group(self.user, self.group, self.grouping, remove_existing=False)
        self.assertFalse(result["success"])
        self.assertIn("existing_group_id", result)

    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_assign_user_moodle_sync(self, mock_moodle):
        mock_moodle.add_group_members.return_value = True
        self.group.moodle_id = 500
        self.group.save()

        result = assign_user_to_group(self.user, self.group, self.grouping)
        self.assertTrue(result["success"])
        self.assertTrue(result["moodle_synced"])
        mock_moodle.add_group_members.assert_called_once()

    def test_assign_user_respects_moodle_member_count_capacity(self):
        self.settings.max_group_size = 2
        self.settings.save()
        self.group.moodle_member_count = 2
        self.group.save()

        result = assign_user_to_group(self.user, self.group, self.grouping)
        self.assertFalse(result["success"])
        self.assertIn("full", result["error"].lower())


class MoodleMemberCountCapacityTests(TestCase):
    def setUp(self):
        self.grouping = Grouping.objects.create(assignment_id=400, course_id=10)
        self.settings = GroupingSettings.objects.create(
            grouping=self.grouping, max_group_size=3
        )
        self.group_a = Group.objects.create(
            name="Group A", type=Group.TYPE_ACADEMIC, member_limit=3
        )
        self.group_b = Group.objects.create(
            name="Group B", type=Group.TYPE_ACADEMIC, member_limit=3,
            moodle_member_count=2,
        )
        self.grouping.groups.add(self.group_a, self.group_b)
        self.user = create_test_user("uid-cap", "capuser", "cap@example.com")

    def test_find_group_skips_full_moodle_count(self):
        result = find_best_group_for_user(self.user.firebase_uid, self.grouping.id)
        self.assertTrue(result["success"])
        self.assertEqual(result["group_id"], self.group_b.id)

    def test_find_group_all_full_via_moodle_count(self):
        self.group_a.moodle_member_count = 3
        self.group_a.save()
        self.group_b.moodle_member_count = 3
        self.group_b.save()

        result = find_best_group_for_user(self.user.firebase_uid, self.grouping.id)
        self.assertFalse(result["success"])
        self.assertIn("capacity", result["error"].lower())

    def test_get_available_capacity_includes_moodle_count(self):
        self.group_b.moodle_member_count = 2
        self.group_b.save()
        self.assertEqual(self.group_b.get_available_capacity(), 1)


class PushGroupingToMoodleTests(TestCase):
    def setUp(self):
        self.grouping = Grouping.objects.create(
            assignment_id=500, course_id=20
        )
        GroupingSettings.objects.create(grouping=self.grouping, max_group_size=5)
        self.group = Group.objects.create(
            name="Push Group", type=Group.TYPE_ACADEMIC, member_limit=5
        )
        self.grouping.groups.add(self.group)

    def test_push_fails_without_course_id(self):
        self.grouping.course_id = None
        self.grouping.save()
        result = push_grouping_to_moodle(self.grouping.id, assignment_id=500)
        self.assertFalse(result["success"])
        self.assertIn("course", result["error"].lower())

    def test_push_fails_for_missing_grouping(self):
        result = push_grouping_to_moodle(99999, assignment_id=500)
        self.assertFalse(result["success"])
        self.assertIn("not found", result["error"].lower())

    @patch("django_app.services.group_assignment_service.get_assignment")
    @patch("django_app.services.group_assignment_service.moodle_groupings")
    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_push_creates_moodle_grouping_when_missing(self, mock_groups, mock_groupings, mock_get_assignment):
        mock_get_assignment.return_value = {'id': 500, 'cmid': 600}
        mock_groupings.get_or_create_grouping.return_value = 101
        mock_groupings.update_assignment_grouping.return_value = {'status': True}
        mock_groupings.get_grouping.return_value = []
        mock_groupings.assign_group_to_grouping.return_value = True
        mock_groups.create_group.return_value = 201
        mock_groups.add_group_members.return_value = True
        mock_groups.get_group_members.return_value = []

        result = push_grouping_to_moodle(self.grouping.id, assignment_id=500)

        self.assertTrue(result["success"])
        mock_groupings.get_or_create_grouping.assert_called_once()
        mock_groupings.update_assignment_grouping.assert_called_once_with(
            cmid=600, grouping_id=101, group_mode=1
        )
        self.grouping.refresh_from_db()
        self.assertEqual(self.grouping.moodle_id, 101)

    @patch("django_app.services.group_assignment_service.get_assignment")
    @patch("django_app.services.group_assignment_service.moodle_groupings")
    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_push_sets_groupmode_on_existing_moodle_grouping(self, mock_groups, mock_groupings, mock_get_assignment):
        self.grouping.moodle_id = 999
        self.grouping.save()
        mock_get_assignment.return_value = {'id': 500, 'cmid': 600}
        mock_groupings.get_grouping.return_value = []
        mock_groupings.update_assignment_grouping.return_value = {'status': True}
        mock_groupings.assign_group_to_grouping.return_value = True
        mock_groups.create_group.return_value = 301
        mock_groups.add_group_members.return_value = True
        mock_groups.get_group_members.return_value = []

        result = push_grouping_to_moodle(self.grouping.id, assignment_id=500)

        self.assertTrue(result["success"])
        mock_groupings.update_assignment_grouping.assert_called_once_with(
            cmid=600, grouping_id=999, group_mode=1
        )
        mock_groupings.get_or_create_grouping.assert_not_called()

    @patch("django_app.services.group_assignment_service.get_assignment")
    @patch("django_app.services.group_assignment_service.moodle_groupings")
    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_push_does_not_duplicate_existing_moodle_groups(self, mock_groups, mock_groupings, mock_get_assignment):
        self.grouping.moodle_id = 999
        self.grouping.save()
        self.group.moodle_id = 777
        self.group.save()

        mock_get_assignment.return_value = {'id': 500, 'cmid': 600}
        mock_groupings.get_grouping.return_value = [
            {'id': 999, 'groups': [{'id': 777}]}
        ]
        mock_groupings.update_assignment_grouping.return_value = {'status': True}
        mock_groups.get_group_members.return_value = []

        push_grouping_to_moodle(self.grouping.id, assignment_id=500)

        mock_groupings.assign_group_to_grouping.assert_not_called()

    @patch("django_app.services.group_assignment_service.get_assignment")
    @patch("django_app.services.group_assignment_service.moodle_groupings")
    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_push_falls_back_to_assignment_id_when_cmid_missing(self, mock_groups, mock_groupings, mock_get_assignment):
        mock_get_assignment.return_value = {'id': 500}
        mock_groupings.get_or_create_grouping.return_value = 101
        mock_groupings.update_assignment_grouping.return_value = {'status': True}
        mock_groupings.get_grouping.return_value = []
        mock_groupings.assign_group_to_grouping.return_value = True
        mock_groups.create_group.return_value = 201
        mock_groups.add_group_members.return_value = True
        mock_groups.get_group_members.return_value = []

        result = push_grouping_to_moodle(self.grouping.id, assignment_id=500)

        self.assertTrue(result["success"])
        mock_groupings.update_assignment_grouping.assert_called_once_with(
            cmid=500, grouping_id=101, group_mode=1
        )


class SyncMoodleMembersTests(TestCase):
    def setUp(self):
        self.grouping = Grouping.objects.create(assignment_id=600, course_id=30)
        GroupingSettings.objects.create(grouping=self.grouping, max_group_size=5)
        self.group = Group.objects.create(
            name="Sync Group", type=Group.TYPE_ACADEMIC,
            member_limit=5, moodle_id=800
        )
        self.grouping.groups.add(self.group)

    def test_sync_fails_for_missing_grouping(self):
        result = sync_moodle_members_to_groups(99999)
        self.assertFalse(result["success"])

    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_sync_updates_moodle_member_count_for_unknown_users(self, mock_groups):
        mock_groups.get_group_members.return_value = [
            {'id': 9001}, {'id': 9002}
        ]

        result = sync_moodle_members_to_groups(self.grouping.id)

        self.assertTrue(result["success"])
        self.group.refresh_from_db()
        self.assertEqual(self.group.moodle_member_count, 2)
        self.assertEqual(result["moodle_only_members"], 2)

    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_sync_creates_django_membership_for_known_moodle_user(self, mock_groups):
        user = create_test_user("uid-sync", "syncuser", "sync@example.com", moodle_id=9003)
        mock_groups.get_group_members.return_value = [{'id': 9003}]

        result = sync_moodle_members_to_groups(self.grouping.id)

        self.assertTrue(result["success"])
        self.assertTrue(Membership.objects.filter(user=user, group=self.group).exists())
        self.group.refresh_from_db()
        self.assertEqual(self.group.moodle_member_count, 0)

    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_sync_does_not_duplicate_existing_django_membership(self, mock_groups):
        user = create_test_user("uid-dup", "dupuser", "dup@example.com", moodle_id=9004)
        Membership.objects.create(user=user, group=self.group, role=Membership.ROLE_MEMBER)
        mock_groups.get_group_members.return_value = [{'id': 9004}]

        sync_moodle_members_to_groups(self.grouping.id)

        self.assertEqual(
            Membership.objects.filter(user=user, group=self.group).count(), 1
        )

    @patch("django_app.services.group_assignment_service.moodle_groups")
    def test_sync_skips_groups_without_moodle_id(self, mock_groups):
        no_moodle_group = Group.objects.create(
            name="No Moodle", type=Group.TYPE_ACADEMIC, member_limit=5
        )
        self.grouping.groups.add(no_moodle_group)
        mock_groups.get_group_members.return_value = [{'id': 9005}]

        result = sync_moodle_members_to_groups(self.grouping.id)

        self.assertTrue(result["success"])
        mock_groups.get_group_members.assert_called_once_with(800)
