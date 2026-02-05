import 'package:dcu_groups/models/user.dart';
import 'package:flutter/foundation.dart';
import 'package:dcu_groups/models/group.dart';

class GroupNotifier extends ChangeNotifier {
  Group? _group;

  final List<UserSearch> _tempSelectedUsers = [];

  GroupNotifier(this._group);

  Group? get group => _group;

  List<UserSearch> get tempSelectedUsers =>
      List.unmodifiable(_tempSelectedUsers);

  void setGroup(Group g) {
    _group = g;
    notifyListeners();
  }

  void addTempMember(UserSearch user) {
    if (!_tempSelectedUsers.any((u) => u.firebaseUid == user.firebaseUid)) {
      _tempSelectedUsers.add(user);
      notifyListeners();
    }
  }

  void removeTempMember(UserSearch user) {
    _tempSelectedUsers.removeWhere((u) => u.firebaseUid == user.firebaseUid);
    notifyListeners();
  }

  void clearTempMembers() {
    _tempSelectedUsers.clear();
    notifyListeners();
  }


  void update({
    String? name,
    int? moodleGroupingId,
    int? moodleId,
    int? leaderId,
  }) {
    if (_group == null) return;

    _group = Group(
      id: _group!.id,
      name: name ?? _group!.name,
      moodleGroupingId: moodleGroupingId ?? _group!.moodleGroupingId,
      moodleId: moodleId ?? _group!.moodleId,
      leaderId: leaderId ?? _group!.leaderId,
      createdAt: _group!.createdAt,
      members: _group!.members,
    );
    notifyListeners();
  }

  void addMember(Membership member) {
    if (_group == null) return;

    final updatedMembers = List<Membership>.from(_group!.members)..add(member);
    _group = Group(
      id: _group!.id,
      name: _group!.name,
      moodleGroupingId: _group!.moodleGroupingId,
      moodleId: _group!.moodleId,
      leaderId: _group!.leaderId,
      createdAt: _group!.createdAt,
      members: updatedMembers,
    );
    notifyListeners();
  }

  void removeMember(String userId) {
    if (_group == null) return;

    final updatedMembers = _group!.members
        .where((m) => m.userId != userId)
        .toList();
    _group = Group(
      id: _group!.id,
      name: _group!.name,
      moodleGroupingId: _group!.moodleGroupingId,
      moodleId: _group!.moodleId,
      leaderId: _group!.leaderId,
      createdAt: _group!.createdAt,
      members: updatedMembers,
    );
    notifyListeners();
  }

  void updateMemberRole(String userId, String newRole) {
    if (_group == null) return;

    final updatedMembers = _group!.members.map((m) {
      if (m.userId == userId) {
        return Membership(id: m.id, userId: m.userId, role: newRole);
      }
      return m;
    }).toList();

    _group = Group(
      id: _group!.id,
      name: _group!.name,
      moodleGroupingId: _group!.moodleGroupingId,
      moodleId: _group!.moodleId,
      leaderId: _group!.leaderId,
      createdAt: _group!.createdAt,
      members: updatedMembers,
    );
    notifyListeners();
  }
}
