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
  final group_models.Group? group;
  final VoidCallback? onComplete;

  const GroupSetupFlow({super.key, this.group, this.onComplete});

  @override
  State<GroupSetupFlow> createState() => _GroupSetupFlowState();
}

class _GroupSetupFlowState extends State<GroupSetupFlow> {
  late final PageController _pageController;
  late final GroupNotifier _groupNotifier;

  int _currentStep = 0;
  bool _isLoading = false;
  List<group_models.Category> _availableCategories = [];
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();

    _isEditMode = widget.group != null;
    _pageController = PageController();

    _groupNotifier = GroupNotifier(
      widget.group ??
          group_models.Group(
            name: '',
            type: group_models.GroupType.regular,
            memberLimit: 50,
          ),
    );

    _loadCategories();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _groupNotifier.dispose();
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

  void nextStep() {
    if (_currentStep < 2) {
      setState(() => _currentStep++);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  void prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    }
  }

  Future<void> _resetFlow(group_models.Group updatedGroup) async {
    setState(() {
      _currentStep = 0;
      _groupNotifier.setGroup(updatedGroup);
      _groupNotifier.clearTempMembers();
    });

    await _pageController.animateToPage(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditMode
                ? 'Group updated successfully'
                : 'Group created successfully',
          ),
          backgroundColor: Colors.green,
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  Future<void> finalSubmit() async {
    final draft = _groupNotifier.group;
    if (draft == null || draft.name.isEmpty) {
      _showError("Group details are incomplete.");
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isEditMode && draft.id != null) {
        await _updateExistingGroup(draft);
      } else {
        await _createNewGroup(draft);
      }
    } catch (e) {
      dev.log('Error in finalSubmit: $e', name: 'GroupSetup');
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _createNewGroup(group_models.Group draft) async {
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

    _groupNotifier.setGroup(createdGroup);

    for (final user in _groupNotifier.tempSelectedUsers) {
      final success = await GroupDatabase.instance.addMemberToGroup(
        groupId: createdGroup.id!,
        userId: user.firebaseUid,
      );

      if (success) {
        _groupNotifier.addMember(
          group_models.Membership(
            userId: user.firebaseUid,
            userDisplayName: user.displayName,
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

    _groupNotifier.clearTempMembers();
    dev.log('Setup complete: ${createdGroup.name}', name: 'GroupSetup');

    if (widget.onComplete != null) {
      widget.onComplete!();
    } else if (mounted) {
      GoRouter.of(context).go('/dashboard');
    }
  }

  Future<void> _updateExistingGroup(group_models.Group draft) async {
    final updatedGroup = await GroupDatabase.instance.updateGroup(
      groupId: draft.id!,
      name: draft.name,
      type: draft.type,
      categories: draft.categories,
      memberLimit: draft.memberLimit,
      moodleGroupingId: draft.moodleGroupingId,
    );

    if (updatedGroup == null) {
      throw Exception('Failed to update group');
    }

    final currentMemberIds = draft.members.map((m) => m.userId).toSet();
    final newMemberIds = _groupNotifier.tempSelectedUsers
        .map((u) => u.firebaseUid)
        .toSet();

    for (final user in _groupNotifier.tempSelectedUsers) {
      if (!currentMemberIds.contains(user.firebaseUid)) {
        final success = await GroupDatabase.instance.addMemberToGroup(
          groupId: draft.id!,
          userId: user.firebaseUid,
        );

        if (success) {
          _groupNotifier.addMember(
            group_models.Membership(
              userId: user.firebaseUid,
              userDisplayName: user.displayName,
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
    }

    for (final member in draft.members) {
      if (!newMemberIds.contains(member.userId) && !member.isLeader) {
        await GroupDatabase.instance.removeMemberFromGroup(
          groupId: draft.id!,
          userId: member.userId,
        );
        _groupNotifier.removeMember(member.userId);
      }
    }

    dev.log('Update complete: ${updatedGroup.name}', name: 'GroupSetup');

    final refreshedGroup = await GroupDatabase.instance.getGroup(draft.id!);
    
    if (refreshedGroup != null) {
      await _resetFlow(refreshedGroup);
      
      if (widget.onComplete != null) {
        widget.onComplete!();
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: prevStep,
              )
            : IconButton(
                icon: const Icon(Icons.close),
                onPressed: () {
                  if (_isEditMode && widget.group?.id != null) {
                    if (widget.onComplete != null) {
                      widget.onComplete!();
                    } else {
                      context.go('/group/${widget.group!.id}');
                    }
                  } else {
                    context.go('/dashboard');
                  }
                },
              ),
        title: Text(_isEditMode ? 'Edit Group' : 'Create Group'),
      ),
      body: ListenableBuilder(
        listenable: _groupNotifier,
        builder: (context, child) {
          final currentGroup = _groupNotifier.group;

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
                        value: (_currentStep + 1) / 3,
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Expanded(
                      child: PageView(
                        controller: _pageController,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          GroupDetailsStep(
                            notifier: _groupNotifier,
                            availableCategories: _availableCategories,
                            onNext: nextStep,
                          ),
                          AddMembersStep(
                            group: currentGroup!,
                            notifier: _groupNotifier,
                            isEditMode: _isEditMode,
                            onNext: nextStep,
                          ),
                          ConfirmationStep(
                            notifier: _groupNotifier,
                            onBack: prevStep,
                            onConfirm: finalSubmit,
                            isEditMode: _isEditMode,
                          ),
                        ],
                      ),
                    ),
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