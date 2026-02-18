import 'package:dcu_groups/services/db/models/models.dart' as group_models;
import 'package:flutter/foundation.dart';

class GroupNotifier extends ChangeNotifier {
  group_models.Group? _group;
  final List<group_models.UserSearch> _tempSelectedUsers = [];

  GroupNotifier(this._group);

  group_models.Group? get group => _group;
  List<group_models.UserSearch> get tempSelectedUsers =>
      List.unmodifiable(_tempSelectedUsers);

  void setGroup(group_models.Group g) {
    _group = g;
    notifyListeners();
  }

  void addTempMember(group_models.UserSearch user) {
    if (!_tempSelectedUsers.any((u) => u.firebaseUid == user.firebaseUid)) {
      _tempSelectedUsers.add(user);
      notifyListeners();
    }
  }

  void removeTempMember(group_models.UserSearch user) {
    _tempSelectedUsers.removeWhere((u) => u.firebaseUid == user.firebaseUid);
    notifyListeners();
  }

  void clearTempMembers() {
    _tempSelectedUsers.clear();
    notifyListeners();
  }

  void update({
    String? name,
    group_models.GroupType? type,
    List<group_models.Category>? categories,
    int? memberLimit,
    int? moodleGroupingId,
    int? moodleId,
    int? leaderId,
    group_models.Course? course,
    group_models.Assignment? assignment,
    int? moodleCourseId,
    int? moodleAssignmentId,
  }) {
    if (_group == null) return;

    _group = group_models.Group(
      id: _group!.id,
      name: name ?? _group!.name,
      type: type ?? _group!.type,
      categories: categories ?? _group!.categories,
      memberLimit: memberLimit ?? _group!.memberLimit,
      moodleGroupingId: moodleGroupingId ?? _group!.moodleGroupingId,
      moodleId: moodleId ?? _group!.moodleId,
      leaderId: leaderId.toString() ?? _group!.leaderId,
      members: _group!.members,
      memberCount: _group!.memberCount,
      createdAt: _group!.createdAt,
    );

    notifyListeners();
  }

  void addMember(group_models.Membership member) {
    if (_group == null) return;
    final updatedMembers = List<group_models.Membership>.from(_group!.members)
      ..add(member);
    _group = _group!.copyWith(
      members: updatedMembers,
      memberCount: updatedMembers.length,
    );
    notifyListeners();
  }

  void removeMember(String userId) {
    if (_group == null) return;
    final updatedMembers = _group!.members
        .where((m) => m.userId != userId)
        .toList();
    _group = _group!.copyWith(
      members: updatedMembers,
      memberCount: updatedMembers.length,
    );
    notifyListeners();
  }

  void updateMemberRole(String userId, String newRole) {
    if (_group == null) return;
    final updatedMembers = _group!.members.map((m) {
      if (m.userId == userId) {
        return group_models.Membership(
          id: m.id,
          userId: m.userId,
          userDisplayName: m.userDisplayName,
          role: newRole,
          joinedAt: m.joinedAt,
        );
      }
      return m;
    }).toList();
    _group = _group!.copyWith(members: updatedMembers);
    notifyListeners();
  }
}
