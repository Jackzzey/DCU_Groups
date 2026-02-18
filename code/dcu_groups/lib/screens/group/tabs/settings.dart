import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/flows/group_setup/group_setup_flow.dart';

class SettingsTab extends StatelessWidget {
  final Group group;
  final VoidCallback onGroupUpdated;

  const SettingsTab({
    super.key,
    required this.group,
    required this.onGroupUpdated,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GroupSetupFlow(
        group: group,
        onComplete: () {
          onGroupUpdated();
        },
      ),
    );
  }
}