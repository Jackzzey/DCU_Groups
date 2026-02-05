import 'package:dcu_groups/flows/group_setup/steps/add_members.dart';
import 'package:dcu_groups/flows/group_setup/steps/group_details.dart';
import 'package:dcu_groups/flows/group_setup/steps/confirmation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/models/group.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';
import 'dart:developer' as dev;

class GroupSetupFlow extends StatefulWidget {
  final String currentStep;
  const GroupSetupFlow({super.key, required this.currentStep});

  @override
  State<GroupSetupFlow> createState() => _GroupSetupFlowState();
}

class _GroupSetupFlowState extends State<GroupSetupFlow> {
  static const List<String> _stepNames = [
    'group-details',
    'add-members',
    'confirmation',
  ];

  bool _isLoading = false;
  late final GroupNotifier _groupNotifier;

  @override
  void initState() {
    super.initState();
    _groupNotifier = GroupNotifier(Group(id: 0, name: '', moodleGroupingId: 0));
  }

  @override
  void dispose() {
    _groupNotifier.dispose();
    super.dispose();
  }

  int get currentStepIndex {
    final index = _stepNames.indexOf(widget.currentStep);
    return index != -1 ? index : 0;
  }

  void _navigateToStep(int index) {
    if (index >= 0 && index < _stepNames.length) {
      context.go('/group/setup/${_stepNames[index]}');
    }
  }

  void nextStep() => _navigateToStep(currentStepIndex + 1);
  void prevStep() => _navigateToStep(currentStepIndex - 1);

  Future<void> finalSubmit() async {
    final draft = _groupNotifier.group;
    if (draft == null || draft.name.isEmpty) {
      _showError("Group details are incomplete.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final idToken = await Auth.getIdToken();
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      };

      final groupBody = {
        'name': draft.name,
        'moodle_grouping_id': draft.moodleGroupingId,
      };

      final response = await Server.instance.post<Map<String, dynamic>>(
        '/api/groups/',
        groupBody,
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        final createdGroup = Group.fromJson(response.data!);
        _groupNotifier.setGroup(createdGroup);

        for (final user in _groupNotifier.tempSelectedUsers) {
          final inviteRes = await Server.instance.post(
            '/api/groups/${createdGroup.id}/join/',
            {'user_id': user.firebaseUid},
            headers: headers,
            base: BaseUrl.server,
          );

          if (inviteRes.ok) {
            _groupNotifier.addMember(
              Membership(id: 0, userId: user.firebaseUid, role: 'member'),
            );
          }
        }

        _groupNotifier.clearTempMembers();
        dev.log('Setup complete: ${createdGroup.name}', name: 'GroupSetup');
        
        if (mounted) context.go('/dashboard');
      } else {
        throw Exception(response.message ?? 'Failed to create group');
      }
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Error: $message'), backgroundColor: Colors.red),
    );
  }

  Widget _buildStepWidget(Group? group) {
    switch (widget.currentStep) {
      case 'group-details':
        return GroupDetailsStep(
          onNext: (name, moodleGroupingId) async {
            _groupNotifier.update(
              name: name,
              moodleGroupingId: moodleGroupingId,
            );
            nextStep();
          },
        );
      case 'add-members':
        return AddMembersStep(
          group: group!,
          notifier: _groupNotifier,
          onNext: (users) async {
            nextStep();
          },
        );
      case 'confirmation':
        return ConfirmationStep(
          group: group!,
          selectedUsers: _groupNotifier.tempSelectedUsers,
          onBack: prevStep,
          onConfirm: finalSubmit,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = currentStepIndex;

    return Scaffold(
      appBar: AppBar(
        leading: index > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: prevStep,
              )
            : null,
        title: const Text('Group Setup'),
      ),
      body: ListenableBuilder(
        listenable: _groupNotifier,
        builder: (context, child) {
          final currentGroup = _groupNotifier.group;

          return Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: (index + 1) / _stepNames.length,
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(child: _buildStepWidget(currentGroup)),
                  ],
                ),
              ),
              if (_isLoading) ...[
                const ModalBarrier(dismissible: false, color: Colors.black26),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          );
        },
      ),
    );
  }
}