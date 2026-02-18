import uuid
from django.test import TestCase
from django.core.exceptions import ValidationError
from django_app.models import (
    User,
    Group,
    Membership,
    GroupChat,
    Message,
    Category,
    FriendRequest,
    GroupJoinRequest,
    GroupInvitation,
    GroupCalendarEvent,
    Grouping,
    GroupingSettings,
    GroupRoleProfile,
    StudyProfile,
    Availability,
    WeekdayModel,
    TimeRange,
)
from django.utils import timezone
from datetime import timedelta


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


class UserModelTests(TestCase):
    def test_create_user(self):
        user = create_test_user("uid-m1", "modeluser", "m@example.com")
        self.assertEqual(user.firebase_uid, "uid-m1")
        self.assertEqual(str(user), "modeluser")

    def test_user_friends_m2m(self):
        u1 = create_test_user("uid-f1", "friend1", "f1@example.com")
        u2 = create_test_user("uid-f2", "friend2", "f2@example.com")
        u1.friends.add(u2)
        self.assertIn(u2, u1.friends.all())
        self.assertIn(u1, u2.friends.all())

    def test_user_interests_m2m(self):
        user = create_test_user("uid-int", "intuser", "int@example.com")
        cat, _ = Category.objects.get_or_create(name="Sports")
        user.interests.add(cat)
        self.assertIn(cat, user.interests.all())

    def test_pending_friend_requests_count(self):
        u1 = create_test_user("uid-pfr1", "pfr1", "pfr1@example.com")
        u2 = create_test_user("uid-pfr2", "pfr2", "pfr2@example.com")
        u3 = create_test_user("uid-pfr3", "pfr3", "pfr3@example.com")
        FriendRequest.objects.create(from_user=u2, to_user=u1)
        FriendRequest.objects.create(from_user=u3, to_user=u1)
        self.assertEqual(u1.get_pending_friend_requests_count(), 2)


class GroupModelTests(TestCase):
    def test_create_group(self):
        user = create_test_user("uid-gm", "groupmodel", "gm@example.com")
        group = Group.objects.create(name="Test Group", leader=user, member_limit=5)
        self.assertEqual(str(group), "Test Group")

    def test_group_type_choices(self):
        group = Group.objects.create(name="Academic", type=Group.TYPE_ACADEMIC)
        self.assertEqual(group.type, "academic")

    def test_get_available_capacity(self):
        user = create_test_user("uid-cap", "capuser", "cap@example.com")
        group = Group.objects.create(name="Cap Group", leader=user, member_limit=3)
        Membership.objects.create(user=user, group=group, role=Membership.ROLE_LEADER)
        self.assertEqual(group.get_available_capacity(), 2)

    def test_get_available_capacity_full(self):
        users = [create_test_user(f"uid-capf-{i}", f"capf{i}", f"capf{i}@example.com") for i in range(3)]
        group = Group.objects.create(name="Full Group", leader=users[0], member_limit=3)
        for u in users:
            Membership.objects.create(user=u, group=group, role=Membership.ROLE_MEMBER)
        self.assertEqual(group.get_available_capacity(), 0)


class MembershipModelTests(TestCase):
    def test_membership_str(self):
        user = create_test_user("uid-mem", "memuser", "mem@example.com")
        group = Group.objects.create(name="Mem Group")
        m = Membership.objects.create(user=user, group=group, role=Membership.ROLE_LEADER)
        self.assertIn("Leader", str(m))

    def test_unique_together(self):
        user = create_test_user("uid-uniq", "uniquser", "uniq@example.com")
        group = Group.objects.create(name="Uniq Group")
        Membership.objects.create(user=user, group=group, role=Membership.ROLE_MEMBER)
        with self.assertRaises(Exception):
            Membership.objects.create(user=user, group=group, role=Membership.ROLE_LEADER)


class GroupChatModelTests(TestCase):
    def test_groupchat_str(self):
        group = Group.objects.create(name="Chat Group")
        chat = GroupChat.objects.create(group=group)
        self.assertIn("Chat Group", str(chat))

    def test_message_str(self):
        user = create_test_user("uid-msg", "msguser", "msg@example.com")
        group = Group.objects.create(name="Msg Group")
        Membership.objects.create(user=user, group=group, role=Membership.ROLE_MEMBER)
        chat = GroupChat.objects.create(group=group)
        msg = Message.objects.create(chat=chat, sender=user, content="Hello world!")
        self.assertIn("Hello world!", str(msg))


class CategoryModelTests(TestCase):
    def test_category_creation(self):
        cat = Category.objects.create(name="Tech", description="Technology stuff")
        self.assertEqual(str(cat), "Tech")

    def test_category_unique_name(self):
        Category.objects.create(name="Unique")
        with self.assertRaises(Exception):
            Category.objects.create(name="Unique")


class FriendRequestModelTests(TestCase):
    def test_friend_request_str(self):
        u1 = create_test_user("uid-frm1", "frm1", "frm1@example.com")
        u2 = create_test_user("uid-frm2", "frm2", "frm2@example.com")
        fr = FriendRequest.objects.create(from_user=u1, to_user=u2)
        self.assertIn("pending", str(fr))

    def test_unique_together(self):
        u1 = create_test_user("uid-fru1", "fru1", "fru1@example.com")
        u2 = create_test_user("uid-fru2", "fru2", "fru2@example.com")
        FriendRequest.objects.create(from_user=u1, to_user=u2)
        with self.assertRaises(Exception):
            FriendRequest.objects.create(from_user=u1, to_user=u2)


class GroupJoinRequestModelTests(TestCase):
    def test_join_request_str(self):
        user = create_test_user("uid-gjr", "gjr", "gjr@example.com")
        group = Group.objects.create(name="GJR Group")
        jr = GroupJoinRequest.objects.create(user=user, group=group)
        self.assertIn("pending", str(jr))

    def test_join_request_unique_together(self):
        user = create_test_user("uid-gjru", "gjru", "gjru@example.com")
        group = Group.objects.create(name="GJRU Group")
        GroupJoinRequest.objects.create(user=user, group=group)
        with self.assertRaises(Exception):
            GroupJoinRequest.objects.create(user=user, group=group)


class GroupInvitationModelTests(TestCase):
    def test_invitation_str(self):
        u1 = create_test_user("uid-gi1", "gi1", "gi1@example.com")
        u2 = create_test_user("uid-gi2", "gi2", "gi2@example.com")
        group = Group.objects.create(name="GI Group")
        inv = GroupInvitation.objects.create(from_user=u1, to_user=u2, group=group)
        self.assertIn("invited", str(inv))


class CalendarEventModelTests(TestCase):
    def test_event_str(self):
        user = create_test_user("uid-ce", "ceuser", "ce@example.com")
        group = Group.objects.create(name="CE Group")
        now = timezone.now()
        event = GroupCalendarEvent.objects.create(
            group=group, title="Meeting",
            start_time=now, end_time=now + timedelta(hours=1),
            created_by=user,
        )
        self.assertIn("Meeting", str(event))
        self.assertIn("CE Group", str(event))


class GroupingModelTests(TestCase):
    def test_grouping_str(self):
        g = Grouping.objects.create(assignment_id=42)
        self.assertIn("42", str(g))

    def test_grouping_settings_str(self):
        g = Grouping.objects.create(assignment_id=43)
        settings = GroupingSettings.objects.create(grouping=g)
        self.assertIn("Settings", str(settings))

    def test_grouping_settings_clean_invalid(self):
        g = Grouping.objects.create(assignment_id=44)
        settings = GroupingSettings(grouping=g, min_group_size=10, max_group_size=3)
        with self.assertRaises(ValidationError):
            settings.clean()

    def test_grouping_settings_defaults(self):
        g = Grouping.objects.create(assignment_id=45)
        settings = GroupingSettings.objects.create(grouping=g)
        self.assertEqual(settings.max_group_size, 5)
        self.assertEqual(settings.min_group_size, 2)
        self.assertTrue(settings.auto_group_after_enrollment)
        self.assertEqual(settings.late_joiner_policy, GroupingSettings.LateJoinerChoices.FILL_GAPS)


class AvailabilityModelTests(TestCase):
    def test_weekday_str(self):
        wd, _ = WeekdayModel.objects.get_or_create(name="mon")
        self.assertEqual(str(wd), "Monday")

    def test_time_range_str(self):
        from datetime import time
        tr = TimeRange.objects.create(start_time=time(9, 0), end_time=time(17, 0))
        self.assertIn("09:00", str(tr))
        self.assertIn("17:00", str(tr))

    def test_study_profile_str(self):
        availability = Availability.objects.create()
        sp = StudyProfile.objects.create(
            style=StudyProfile.StudyStyle.GROUP,
            focus=0.8, collaboration=0.9, urgency=0.3,
            availability=availability,
        )
        self.assertIn("group", str(sp))


class GroupRoleProfileModelTests(TestCase):
    def test_group_role_profile_creation(self):
        grp = GroupRoleProfile.objects.create(
            leadership=8, collaboration=7, creativity=6, reliability=9
        )
        self.assertEqual(grp.leadership, 8)
        self.assertEqual(grp.reliability, 9)
