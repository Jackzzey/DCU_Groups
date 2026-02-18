import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'package:dcu_groups/services/db/models/models_group.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter_test/flutter_test.dart';

Group _makeGroup({int id = 1, String name = 'Test Group'}) {
  return Group(id: id, name: name, members: const []);
}

Membership _makeMembership({
  String userId = 'user-1',
  String displayName = 'User One',
  String role = 'Member',
}) {
  return Membership(userId: userId, userDisplayName: displayName, role: role);
}

UserSearch _makeUserSearch({String uid = 'uid-1', String name = 'Search User'}) {
  return UserSearch(firebaseUid: uid, displayName: name);
}

void main() {
  group('GroupNotifier', () {
    late GroupNotifier notifier;
    late Group initialGroup;

    setUp(() {
      initialGroup = _makeGroup();
      notifier = GroupNotifier(initialGroup);
    });

    tearDown(() {
      notifier.dispose();
    });

    test('1. initial group is accessible', () {
      expect(notifier.group, equals(initialGroup));
    });

    test('2. initial tempSelectedUsers is empty', () {
      expect(notifier.tempSelectedUsers, isEmpty);
    });

    test('3. setGroup updates the group', () {
      final newGroup = _makeGroup(id: 2, name: 'New Group');
      notifier.setGroup(newGroup);
      expect(notifier.group?.name, equals('New Group'));
      expect(notifier.group?.id, equals(2));
    });

    test('4. setGroup notifies listeners', () {
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.setGroup(_makeGroup(name: 'Changed'));
      expect(notified, isTrue);
    });

    test('5. addTempMember adds a user', () {
      final user = _makeUserSearch();
      notifier.addTempMember(user);
      expect(notifier.tempSelectedUsers.length, equals(1));
      expect(notifier.tempSelectedUsers.first.firebaseUid, equals('uid-1'));
    });

    test('6. addTempMember does not add duplicate by uid', () {
      final user = _makeUserSearch(uid: 'uid-dup');
      notifier.addTempMember(user);
      notifier.addTempMember(user);
      expect(notifier.tempSelectedUsers.length, equals(1));
    });

    test('7. addTempMember notifies listeners', () {
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.addTempMember(_makeUserSearch());
      expect(notified, isTrue);
    });

    test('8. removeTempMember removes a user', () {
      final user = _makeUserSearch(uid: 'uid-rm');
      notifier.addTempMember(user);
      notifier.removeTempMember(user);
      expect(notifier.tempSelectedUsers, isEmpty);
    });

    test('9. removeTempMember notifies listeners', () {
      final user = _makeUserSearch();
      notifier.addTempMember(user);
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.removeTempMember(user);
      expect(notified, isTrue);
    });

    test('10. clearTempMembers empties the list', () {
      notifier.addTempMember(_makeUserSearch(uid: 'u1'));
      notifier.addTempMember(_makeUserSearch(uid: 'u2'));
      notifier.clearTempMembers();
      expect(notifier.tempSelectedUsers, isEmpty);
    });

    test('11. clearTempMembers notifies listeners', () {
      notifier.addTempMember(_makeUserSearch());
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.clearTempMembers();
      expect(notified, isTrue);
    });

    test('12. update changes name', () {
      notifier.update(name: 'Updated Name');
      expect(notifier.group?.name, equals('Updated Name'));
    });

    test('13. update changes type to academic', () {
      notifier.update(type: GroupType.academic);
      expect(notifier.group?.type, equals(GroupType.academic));
    });

    test('14. update changes memberLimit', () {
      notifier.update(memberLimit: 10);
      expect(notifier.group?.memberLimit, equals(10));
    });

    test('15. update preserves unchanged fields', () {
      final originalName = notifier.group?.name;
      notifier.update(memberLimit: 20);
      expect(notifier.group?.name, equals(originalName));
    });

    test('16. update notifies listeners', () {
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.update(name: 'Notify Test');
      expect(notified, isTrue);
    });

    test('17. update does nothing when group is null', () {
      final nullNotifier = GroupNotifier(null);
      nullNotifier.update(name: 'Should Not Change');
      expect(nullNotifier.group, isNull);
      nullNotifier.dispose();
    });

    test('18. addMember adds member to group', () {
      final member = _makeMembership(userId: 'u-new');
      notifier.addMember(member);
      expect(notifier.group?.members.any((m) => m.userId == 'u-new'), isTrue);
    });

    test('19. addMember updates memberCount', () {
      final initialCount = notifier.group?.memberCount ?? 0;
      notifier.addMember(_makeMembership(userId: 'u-count'));
      expect(notifier.group?.memberCount, equals(initialCount + 1));
    });

    test('20. addMember notifies listeners', () {
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.addMember(_makeMembership());
      expect(notified, isTrue);
    });

    test('21. addMember does nothing when group is null', () {
      final nullNotifier = GroupNotifier(null);
      nullNotifier.addMember(_makeMembership());
      expect(nullNotifier.group, isNull);
      nullNotifier.dispose();
    });

    test('22. removeMember removes member from group', () {
      final member = _makeMembership(userId: 'u-del');
      notifier.addMember(member);
      notifier.removeMember('u-del');
      expect(notifier.group?.members.any((m) => m.userId == 'u-del'), isFalse);
    });

    test('23. removeMember updates memberCount', () {
      final member = _makeMembership(userId: 'u-cnt');
      notifier.addMember(member);
      final countAfterAdd = notifier.group?.memberCount ?? 0;
      notifier.removeMember('u-cnt');
      expect(notifier.group?.memberCount, equals(countAfterAdd - 1));
    });

    test('24. removeMember notifies listeners', () {
      final member = _makeMembership(userId: 'u-notify');
      notifier.addMember(member);
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.removeMember('u-notify');
      expect(notified, isTrue);
    });

    test('25. removeMember does nothing when group is null', () {
      final nullNotifier = GroupNotifier(null);
      nullNotifier.removeMember('any-id');
      expect(nullNotifier.group, isNull);
      nullNotifier.dispose();
    });

    test('26. updateMemberRole changes the role for matching member', () {
      final member = _makeMembership(userId: 'u-role', role: 'Member');
      notifier.addMember(member);
      notifier.updateMemberRole('u-role', 'Leader');
      final updated = notifier.group?.members.firstWhere((m) => m.userId == 'u-role');
      expect(updated?.role, equals('Leader'));
    });

    test('27. updateMemberRole leaves other members unchanged', () {
      notifier.addMember(_makeMembership(userId: 'u-a', role: 'Member'));
      notifier.addMember(_makeMembership(userId: 'u-b', role: 'Member'));
      notifier.updateMemberRole('u-a', 'Leader');
      final b = notifier.group?.members.firstWhere((m) => m.userId == 'u-b');
      expect(b?.role, equals('Member'));
    });

    test('28. updateMemberRole notifies listeners', () {
      notifier.addMember(_makeMembership(userId: 'u-nf'));
      bool notified = false;
      notifier.addListener(() => notified = true);
      notifier.updateMemberRole('u-nf', 'Leader');
      expect(notified, isTrue);
    });

    test('29. updateMemberRole does nothing when group is null', () {
      final nullNotifier = GroupNotifier(null);
      nullNotifier.updateMemberRole('any', 'Leader');
      expect(nullNotifier.group, isNull);
      nullNotifier.dispose();
    });

    test('30. tempSelectedUsers list is unmodifiable', () {
      final list = notifier.tempSelectedUsers;
      expect(() => list.add(_makeUserSearch()), throwsUnsupportedError);
    });

    test('31. multiple listeners all notified on setGroup', () {
      int callCount = 0;
      notifier.addListener(() => callCount++);
      notifier.addListener(() => callCount++);
      notifier.setGroup(_makeGroup(name: 'Multi'));
      expect(callCount, equals(2));
    });

    test('32. GroupNotifier can be initialized with null group', () {
      final nullNotifier = GroupNotifier(null);
      expect(nullNotifier.group, isNull);
      expect(nullNotifier.tempSelectedUsers, isEmpty);
      nullNotifier.dispose();
    });
  });
}
