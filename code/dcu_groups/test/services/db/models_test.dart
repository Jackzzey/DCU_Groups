import 'package:flutter_test/flutter_test.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:dcu_groups/services/db/models/models_group.dart';
import 'package:dcu_groups/services/db/models/models_grouping.dart';
import 'package:dcu_groups/services/db/models/models_moodle.dart';
import 'db_test_data.dart';

void main() {

  group('Category', () {
    test('fromJson creates correct object', () {
      final json = createMockCategoryJson(id: 1, name: 'Sports');
      final cat = Category.fromJson(json);
      expect(cat.id, 1);
      expect(cat.name, 'Sports');
    });

    test('toJson roundtrip', () {
      final json = createMockCategoryJson(id: 2, name: 'Tech');
      final cat = Category.fromJson(json);
      final output = cat.toJson();
      expect(output['id'], 2);
      expect(output['name'], 'Tech');
    });

    test('equality based on id', () {
      final a = Category(id: 1, name: 'A');
      final b = Category(id: 1, name: 'B');
      expect(a, equals(b));
    });

    test('toString returns name', () {
      final cat = Category(id: 1, name: 'Music');
      expect(cat.toString(), 'Music');
    });
  });

  group('TimeRange', () {
    test('fromJson with int values', () {
      final tr = TimeRange.fromJson({'start_time': 9, 'end_time': 17});
      expect(tr.startHour, 9);
      expect(tr.endHour, 17);
    });

    test('fromJson with string values', () {
      final tr = TimeRange.fromJson({'start_time': '09:00', 'end_time': '17:00'});
      expect(tr.startHour, 9);
      expect(tr.endHour, 17);
    });

    test('toJson roundtrip', () {
      const tr = TimeRange(startHour: 8, endHour: 16);
      final json = tr.toJson();
      expect(json['start_time'], 8);
      expect(json['end_time'], 16);
    });
  });

  group('Availability', () {
    test('fromJson creates correct object', () {
      final avail = Availability.fromJson({
        'days': ['mon', 'fri'],
        'time_range': {'start_time': 9, 'end_time': 17},
      });
      expect(avail.days.length, 2);
      expect(avail.days.first, Weekday.mon);
      expect(avail.timeRange.startHour, 9);
    });

    test('fromJson with empty data', () {
      final avail = Availability.fromJson(<String, dynamic>{
        'days': <dynamic>[],
        'time_range': <String, dynamic>{'start_time': 0, 'end_time': 1},
      });
      expect(avail.days, isEmpty);
    });
  });

  group('StudyProfile', () {
    test('fromJson creates correct object', () {
      final sp = StudyProfile.fromJson({
        'style': 'group',
        'focus': 0.8,
        'collaboration': 0.9,
        'urgency': 0.3,
        'availability': {
          'days': ['tue'],
          'time_range': {'start_time': 10, 'end_time': 18},
        },
      });
      expect(sp.style, StudyStyle.group);
      expect(sp.focus, 0.8);
      expect(sp.collaboration, 0.9);
    });

    test('toJson roundtrip', () {
      final sp = StudyProfile.fromJson({
        'style': 'solo',
        'focus': 0.5,
        'collaboration': 0.5,
        'urgency': 0.5,
        'availability': {
          'days': ['mon'],
          'time_range': {'start_time': 9, 'end_time': 17},
        },
      });
      final json = sp.toJson();
      expect(json['style'], 'solo');
      expect(json['focus'], 0.5);
    });
  });

  group('GroupRoleProfile', () {
    test('fromJson creates correct object', () {
      final grp = GroupRoleProfile.fromJson({
        'leadership': 0.8,
        'collaboration': 0.7,
        'creativity': 0.6,
        'reliability': 0.9,
      });
      expect(grp.leadership, 0.8);
      expect(grp.reliability, 0.9);
    });

    test('fromJson with null values defaults to 0', () {
      final grp = GroupRoleProfile.fromJson({});
      expect(grp.leadership, 0.0);
      expect(grp.collaboration, 0.0);
    });
  });

  group('UserModel', () {
    test('fromJson creates correct object', () {
      final json = createMockUserJson(uid: 'test-uid', name: 'Test User');
      final user = UserModel.fromJson(json);
      expect(user.firebaseUid, 'test-uid');
      expect(user.displayName, 'Test User');
      expect(user.moodleId, isNotNull);
      expect(user.degree, 'Computer Science');
    });

    test('toJson roundtrip', () {
      final json = createMockUserJson();
      final user = UserModel.fromJson(json);
      final output = user.toJson();
      expect(output['firebase_uid'], user.firebaseUid);
      expect(output['display_name'], user.displayName);
      expect(output['moodle_id'], user.moodleId);
    });

    test('copyWith updates fields', () {
      final user = UserModel.fromJson(createMockUserJson());
      final updated = user.copyWith(displayName: 'New Name', bio: 'New Bio');
      expect(updated.displayName, 'New Name');
      expect(updated.bio, 'New Bio');
      expect(updated.firebaseUid, user.firebaseUid);
    });

    test('copyWith nullable moodleId', () {
      final user = UserModel.fromJson(createMockUserJson());
      final updated = user.copyWith(moodleId: null);
      expect(updated.moodleId, isNull);
    });

    test('fromJson with missing fields uses defaults', () {
      final user = UserModel.fromJson({
        'firebase_uid': 'uid',
        'display_name': 'Name',
      });
      expect(user.interests, isEmpty);
      expect(user.friends, isEmpty);
      expect(user.study, isNull);
      expect(user.groupDynamic, isNull);
    });
  });

  group('UserSearch', () {
    test('fromJson creates correct object', () {
      final us = UserSearch.fromJson({
        'firebase_uid': 'uid-1',
        'display_name': 'Search User',
      });
      expect(us.firebaseUid, 'uid-1');
      expect(us.displayName, 'Search User');
    });

    test('fromJson with missing display_name defaults to Anonymous', () {
      final us = UserSearch.fromJson({'firebase_uid': 'uid-2'});
      expect(us.displayName, 'Anonymous');
    });
  });

  group('Friend', () {
    test('fromJson creates correct object', () {
      final f = Friend.fromJson({
        'firebase_uid': 'friend-1',
        'display_name': 'My Friend',
        'bio': 'Hi!',
        'pronouns': 'She/Her',
      });
      expect(f.firebaseUid, 'friend-1');
      expect(f.displayName, 'My Friend');
    });

    test('toJson roundtrip', () {
      final f = Friend(firebaseUid: 'f1', displayName: 'F1');
      final json = f.toJson();
      expect(json['firebase_uid'], 'f1');
    });
  });

  group('FriendRequest', () {
    test('fromJson creates correct object', () {
      final fr = FriendRequest.fromJson({
        'id': 1,
        'from_user': 'from-uid',
        'to_user': 'to-uid',
        'from_user_display_name': 'From',
        'to_user_display_name': 'To',
        'status': 'pending',
        'created_at': '2024-01-01T00:00:00.000Z',
        'updated_at': '2024-01-01T00:00:00.000Z',
      });
      expect(fr.id, 1);
      expect(fr.isPending, isTrue);
      expect(fr.isAccepted, isFalse);
    });
  });

  group('Group', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupJson(id: 10, name: 'My Group');
      final group = Group.fromJson(json);
      expect(group.id, 10);
      expect(group.name, 'My Group');
      expect(group.type, GroupType.regular);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupJson();
      final group = Group.fromJson(json);
      final output = group.toJson();
      expect(output['name'], group.name);
      expect(output['type'], group.type.toJson());
    });

    test('isFull returns true when at capacity', () {
      final group = Group(
        name: 'Full',
        memberLimit: 2,
        memberCount: 2,
      );
      expect(group.isFull, isTrue);
      expect(group.availableSlots, 0);
    });

    test('isFull returns false when has space', () {
      final group = Group(
        name: 'Open',
        memberLimit: 5,
        memberCount: 2,
      );
      expect(group.isFull, isFalse);
      expect(group.availableSlots, 3);
    });

    test('copyWith updates fields', () {
      final group = Group(id: 1, name: 'Original');
      final updated = group.copyWith(name: 'Updated');
      expect(updated.name, 'Updated');
      expect(updated.id, 1);
    });
  });

  group('GroupType', () {
    test('toJson and fromJson roundtrip', () {
      for (final type in GroupType.values) {
        final json = type.toJson();
        final parsed = GroupType.fromJson(json);
        expect(parsed, type);
      }
    });

    test('fromJson unknown defaults to regular', () {
      expect(GroupType.fromJson('unknown'), GroupType.regular);
    });

    test('displayName is correct', () {
      expect(GroupType.academic.displayName, 'Academic');
      expect(GroupType.clubSociety.displayName, 'Club & Society');
      expect(GroupType.regular.displayName, 'Regular');
    });
  });

  group('GroupRole', () {
    test('displayString is correct', () {
      expect(GroupRole.owner.displayString, 'Leader');
      expect(GroupRole.admin.displayString, 'Administrator');
      expect(GroupRole.member.displayString, 'Member');
    });

    test('fromString roundtrip', () {
      expect(GroupRoleExtension.fromString('Leader'), GroupRole.owner);
      expect(GroupRoleExtension.fromString('Administrator'), GroupRole.admin);
      expect(GroupRoleExtension.fromString('Member'), GroupRole.member);
      expect(GroupRoleExtension.fromString('Unknown'), isNull);
    });
  });

  group('Membership', () {
    test('fromJson creates correct object', () {
      final json = createMockMembershipJson(
        userId: 'user-1',
        displayName: 'User One',
        role: 'Leader',
      );
      final m = Membership.fromJson(json);
      expect(m.userId, 'user-1');
      expect(m.userDisplayName, 'User One');
      expect(m.isLeader, isTrue);
    });

    test('isLeader false for member role', () {
      final m = Membership.fromJson(
        createMockMembershipJson(role: 'Member'),
      );
      expect(m.isLeader, isFalse);
    });

    test('toJson roundtrip', () {
      final json = createMockMembershipJson();
      final m = Membership.fromJson(json);
      final output = m.toJson();
      expect(output['user_id'], m.userId);
      expect(output['role'], m.role);
    });
  });

  group('GroupChat', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupChatJson(id: 5, groupId: 10);
      final chat = GroupChat.fromJson(json);
      expect(chat.id, 5);
      expect(chat.groupId, 10);
      expect(chat.messages.length, 1);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupChatJson();
      final chat = GroupChat.fromJson(json);
      final output = chat.toJson();
      expect(output['group'], chat.groupId);
    });
  });

  group('Message', () {
    test('fromJson creates correct object', () {
      final json = createMockMessageJson(id: 1, chatId: 5, content: 'Hello');
      final msg = Message.fromJson(json);
      expect(msg.id, 1);
      expect(msg.chatId, 5);
      expect(msg.content, 'Hello');
    });

    test('toJson roundtrip', () {
      final json = createMockMessageJson();
      final msg = Message.fromJson(json);
      final output = msg.toJson();
      expect(output['content'], msg.content);
      expect(output['chat'], msg.chatId);
    });
  });

  group('CalendarEvent', () {
    test('fromJson creates correct object', () {
      final json = createMockCalendarEventJson(id: 1, title: 'Meeting');
      final event = CalendarEvent.fromJson(json);
      expect(event.id, 1);
      expect(event.title, 'Meeting');
    });

    test('toJson roundtrip', () {
      final json = createMockCalendarEventJson();
      final event = CalendarEvent.fromJson(json);
      final output = event.toJson();
      expect(output['title'], event.title);
      expect(output['group'], event.groupId);
    });

    test('copyWith updates fields', () {
      final event = CalendarEvent.fromJson(
        createMockCalendarEventJson(title: 'Original'),
      );
      final updated = event.copyWith(title: 'Updated');
      expect(updated.title, 'Updated');
      expect(updated.groupId, event.groupId);
    });
  });

  group('GroupJoinRequest', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupJoinRequestJson(id: 1);
      final req = GroupJoinRequest.fromJson(json);
      expect(req.id, 1);
      expect(req.status, RequestStatus.pending);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupJoinRequestJson();
      final req = GroupJoinRequest.fromJson(json);
      final output = req.toJson();
      expect(output['status'], 'pending');
    });
  });

  group('GroupInvitation', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupInvitationJson(id: 1);
      final inv = GroupInvitation.fromJson(json);
      expect(inv.id, 1);
      expect(inv.status, RequestStatus.pending);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupInvitationJson();
      final inv = GroupInvitation.fromJson(json);
      final output = inv.toJson();
      expect(output['status'], 'pending');
    });
  });

  group('RequestStatus', () {
    test('toJson and fromJson roundtrip', () {
      for (final s in RequestStatus.values) {
        final json = s.toJson();
        final parsed = RequestStatus.fromJson(json);
        expect(parsed, s);
      }
    });

    test('fromJson unknown defaults to pending', () {
      expect(RequestStatus.fromJson('unknown'), RequestStatus.pending);
    });
  });

  group('GroupingSettings', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupingSettingsJson();
      final settings = GroupingSettings.fromJson(json);
      expect(settings.maxGroupSize, 5);
      expect(settings.minGroupSize, 2);
      expect(settings.lateJoinerPolicy, LateJoinerPolicy.fillGaps);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupingSettingsJson();
      final settings = GroupingSettings.fromJson(json);
      final output = settings.toJson();
      expect(output['max_group_size'], 5);
      expect(output['late_joiner_policy'], 'fill_gaps');
    });

    test('copyWith updates fields', () {
      final settings = GroupingSettings.fromJson(createMockGroupingSettingsJson());
      final updated = settings.copyWith(maxGroupSize: 10);
      expect(updated.maxGroupSize, 10);
      expect(updated.minGroupSize, settings.minGroupSize);
    });
  });

  group('LateJoinerPolicy', () {
    test('toJson and fromJson roundtrip', () {
      for (final p in LateJoinerPolicy.values) {
        final json = p.toJson();
        final parsed = LateJoinerPolicy.fromJson(json);
        expect(parsed, p);
      }
    });

    test('fromJson unknown defaults to fillGaps', () {
      expect(LateJoinerPolicy.fromJson('unknown'), LateJoinerPolicy.fillGaps);
    });

    test('displayName is correct', () {
      expect(LateJoinerPolicy.fillGaps.displayName, 'Fill Gaps');
      expect(LateJoinerPolicy.overflow.displayName, 'Overflow');
    });
  });

  group('Grouping', () {
    test('fromJson creates correct object', () {
      final json = createMockGroupingJson(assignmentId: 42);
      final grouping = Grouping.fromJson(json);
      expect(grouping.assignmentId, 42);
      expect(grouping.settings, isNotNull);
    });

    test('toJson roundtrip', () {
      final json = createMockGroupingJson();
      final grouping = Grouping.fromJson(json);
      final output = grouping.toJson();
      expect(output['assignment_id'], grouping.assignmentId);
    });

    test('copyWith updates fields', () {
      final grouping = Grouping.fromJson(createMockGroupingJson());
      final updated = grouping.copyWith(assignmentId: 99);
      expect(updated.assignmentId, 99);
    });
  });

  group('Course (Moodle)', () {
    test('fromJson creates correct object', () {
      final json = createMockCourseJson(id: 10, fullname: 'Networks');
      final course = Course.fromJson(json);
      expect(course.id, 10);
      expect(course.fullname, 'Networks');
    });

    test('toJson roundtrip', () {
      final json = createMockCourseJson();
      final course = Course.fromJson(json);
      final output = course.toJson();
      expect(output['id'], course.id);
      expect(output['fullname'], course.fullname);
    });

    test('copyWith updates fields', () {
      final course = Course.fromJson(createMockCourseJson());
      final updated = course.copyWith(fullname: 'Updated');
      expect(updated.fullname, 'Updated');
    });

    test('toString returns fullname', () {
      final course = Course.fromJson(createMockCourseJson(fullname: 'Test'));
      expect(course.toString(), 'Test');
    });

    test('fromJson with shortname fallback', () {
      final course = Course.fromJson({
        'id': 1,
        'shortname': 'CS101',
      });
      expect(course.name, 'CS101');
    });
  });

  group('Assignment (Moodle)', () {
    test('fromJson creates correct object', () {
      final json = createMockAssignmentJson(id: 5, name: 'Quiz 1');
      final assignment = Assignment.fromJson(json);
      expect(assignment.id, 5);
      expect(assignment.name, 'Quiz 1');
      expect(assignment.isGroup, isTrue);
    });

    test('toJson roundtrip', () {
      final json = createMockAssignmentJson();
      final assignment = Assignment.fromJson(json);
      final output = assignment.toJson();
      expect(output['id'], assignment.id);
      expect(output['name'], assignment.name);
    });

    test('fromJson with unix timestamp dueDate', () {
      final assignment = Assignment.fromJson({
        'id': 1,
        'name': 'Test',
        'course': 1,
        'duedate': 1704067200,
      });
      expect(assignment.dueDate, isNotNull);
    });

    test('toString returns name', () {
      final a = Assignment.fromJson(createMockAssignmentJson(name: 'Test'));
      expect(a.toString(), 'Test');
    });
  });

  group('MoodleGroup', () {
    test('fromJson creates correct object', () {
      final group = MoodleGroup.fromJson({
        'id': 1,
        'name': 'Group A',
        'courseid': 10,
        'members': [
          {
            'userids': [1, 2, 3]
          }
        ],
      });
      expect(group.id, 1);
      expect(group.name, 'Group A');
      expect(group.members.length, 1);
      expect(group.members.first.userIds, [1, 2, 3]);
    });

    test('toJson roundtrip', () {
      final group = MoodleGroup.fromJson({
        'id': 1,
        'name': 'Group B',
        'members': [],
      });
      final output = group.toJson();
      expect(output['id'], 1);
      expect(output['name'], 'Group B');
    });
  });

  group('MoodleGroupMember', () {
    test('fromJson creates correct object', () {
      final m = MoodleGroupMember.fromJson({
        'userids': [10, 20, 30],
      });
      expect(m.userIds, [10, 20, 30]);
    });

    test('fromJson with empty data', () {
      final m = MoodleGroupMember.fromJson({});
      expect(m.userIds, isEmpty);
    });

    test('toJson roundtrip', () {
      const m = MoodleGroupMember(userIds: [1, 2]);
      final json = m.toJson();
      expect(json['userids'], [1, 2]);
    });
  });
}
