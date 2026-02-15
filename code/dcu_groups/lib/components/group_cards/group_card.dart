import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as dev;

mixin GroupCard {
  Group get group;

  void Function(BuildContext, Group)? get onTapOverride => null;

  void onCardClick(BuildContext context) {
    if (onTapOverride != null) {
      dev.log("onTapOverride() called", name: "onCardClick");
      onTapOverride!(context, group);
      return;
    }
    if (group.id == null) return;

    GoRouter.of(context).push('/group/${group.id}');
  }

  Future<GroupRole> getGroupRole() async {
    dev.log("getGroupRole() called", name: "getGroupRole");

    final currentUser = await Auth.fetchServerUser(Auth.user!);

    if (currentUser == null) {
      dev.log(
        "No server user found - defaulting to member",
        name: "getGroupRole",
      );
      return GroupRole.member;
    }

    dev.log(
      "Current user UID: ${currentUser.firebaseUid}",
      name: "getGroupRole",
    );

    final memberEntry = group.members
        .where((m) => m.userId == currentUser.firebaseUid)
        .firstOrNull;

    dev.log("Member entry found: ${memberEntry != null}", name: "getGroupRole");

    dev.log("Role string: ${memberEntry?.role}", name: "getGroupRole");

    final role = GroupRoleExtension.fromString(memberEntry?.role);

    dev.log("Resolved role: $role", name: "getGroupRole");

    return role;
  }
}
