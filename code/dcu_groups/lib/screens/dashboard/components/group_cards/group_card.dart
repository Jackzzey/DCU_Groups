import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/group.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

mixin GroupCard {
  Group get group;

  void onCardClick(BuildContext context) {
    if (group.id != null) {
      GoRouter.of(context).push('/group/${group.id}');
    }
  }

  Future<GroupRole> getGroupRole() async {
    final currentUser = await Auth.fetchServerUser(Auth.user!);
    if (currentUser == null) return GroupRole.member;

    final memberEntry = group.members
        .where((m) => m.userId == currentUser.firebaseUid)
        .firstOrNull;

    return GroupRoleExtension.fromString(memberEntry?.role);
  }
}
