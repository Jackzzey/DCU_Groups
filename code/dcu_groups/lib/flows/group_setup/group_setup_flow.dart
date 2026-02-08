import 'package:dcu_groups/flows/group_setup/steps/add_members.dart';
import 'package:dcu_groups/flows/group_setup/steps/group_details.dart';
import 'package:dcu_groups/flows/group_setup/steps/confirmation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/services/db/models/group.dart' as group_models;
import 'package:dcu_groups/services/db/db.dart';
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

  static GroupNotifier? _sharedNotifier;

  bool _isLoading = false;
  List<group_models.Category> _availableCategories = [];

  @override
  void initState() {
    super.initState();
    
    if (_sharedNotifier == null) {
      _sharedNotifier = GroupNotifier(
        group_models.Group(
          name: '',
          type: group_models.GroupType.regular,
          memberLimit: 50,
        ),
      );
    }
    
    _loadCategories();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);

    try {
      final categories = await GroupDatabase.instance.getCategories();

      if (mounted) {
        setState(() {
          _availableCategories = categories;
        });
      }
    } catch (e) {
      dev.log('Failed to load categories: $e', name: 'GroupSetup');
      if (mounted) {
        _showError('Failed to load categories');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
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
    final draft = _sharedNotifier!.group;
    if (draft == null || draft.name.isEmpty) {
      _showError("Group details are incomplete.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final createdGroup = await GroupDatabase.instance.createGroup(
        name: draft.name,
        type: draft.type,
        categories: draft.categories,
        memberLimit: draft.memberLimit,
        moodleGroupingId: draft.moodleGroupingId,
      );

      if (createdGroup == null) {
        throw Exception('Failed to create group');
      }

      _sharedNotifier!.setGroup(createdGroup);

      for (final user in _sharedNotifier!.tempSelectedUsers) {
        final success = await GroupDatabase.instance.addMemberToGroup(
          groupId: createdGroup.id!,
          userId: user.firebaseUid,
        );

        if (success) {
          _sharedNotifier!.addMember(
            group_models.Membership(
              userId: user.firebaseUid,
              userDisplayName: user.displayName ?? '',
              role: group_models.GroupRole.member.displayString,
            ),
          );
        } else {
          dev.log(
            'Failed to add member: ${user.firebaseUid}',
            name: 'GroupSetup',
          );
        }
      }

      _sharedNotifier!.clearTempMembers();
      dev.log('Setup complete: ${createdGroup.name}', name: 'GroupSetup');

      _sharedNotifier!.dispose();
      _sharedNotifier = null;

      if (mounted) context.go('/dashboard');
    } catch (e) {
      dev.log('Error in finalSubmit: $e', name: 'GroupSetup');
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Error: $message'),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  Widget _buildStepWidget(group_models.Group? group) {
    switch (widget.currentStep) {
      case 'group-details':
        return GroupDetailsStep(
          notifier: _sharedNotifier!,
          availableCategories: _availableCategories,
          onNext: nextStep,
        );
      case 'add-members':
        return AddMembersStep(
          group: group!,
          notifier: _sharedNotifier!,
          onNext: nextStep,
        );
      case 'confirmation':
        return ConfirmationStep(
          notifier: _sharedNotifier!,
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
        listenable: _sharedNotifier!,
        builder: (context, child) {
          final currentGroup = _sharedNotifier!.group;

          return Stack(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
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