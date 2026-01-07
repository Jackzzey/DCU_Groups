import 'package:dcu_groups/models/group.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

mixin GroupCard {
  String get groupId;
  GroupRole? get role;
  void onCardClick(BuildContext context) {
    // print('Group $groupId clicked');
    GoRouter.of(context).push('/group/$groupId');
  }
}
