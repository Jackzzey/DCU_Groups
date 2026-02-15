import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/services/db/db_group.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/screens/group/tabs/barrel.dart';
import 'package:flutter_chat_core/flutter_chat_core.dart';

class GroupScreen extends StatefulWidget {
  final String groupId;
  const GroupScreen({super.key, required this.groupId});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

enum GroupTab {
  chat(label: 'Chat', icon: Icons.message),
  details(label: 'Details', icon: Icons.info_outline_rounded),
  members(label: 'Members', icon: Icons.people_outline_rounded),
  settings(label: 'Settings', icon: Icons.settings_outlined);

  final String label;
  final IconData icon;
  const GroupTab({required this.label, required this.icon});
}

class _GroupScreenState extends State<GroupScreen> {
  GroupTab _currentTab = GroupTab.chat;
  final _chatController = InMemoryChatController();
  Group? _group;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadGroup();
  }

  Future<void> _loadGroup() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final groupId = int.parse(widget.groupId);
      final group = await GroupDatabase.getGroup(groupId);

      if (mounted) {
        setState(() {
          _group = group;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'Failed to load group: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 600;

    if (_isLoading) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_error != null || _group == null) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(_error ?? 'Group not found'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.pop(),
                child: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final group = _group!;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: Column(
        children: [
          Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha(40),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          icon: Icon(
                            Icons.arrow_back,
                            color: colorScheme.onSurface,
                          ),
                          onPressed: () {
                            if (context.canPop()) {
                              context.pop();
                            }
                          },
                        ),
                        PopupMenuButton<String>(
                          icon: Icon(
                            Icons.more_vert,
                            color: colorScheme.onSurface,
                          ),
                          onSelected: (value) {
                            switch (value) {
                              case 'edit':
                                break;
                              case 'notifications':
                                break;
                              case 'leave':
                                break;
                            }
                          },
                          itemBuilder: (context) => [
                            const PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit, size: 20),
                                  SizedBox(width: 12),
                                  Text('Edit Group'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'notifications',
                              child: Row(
                                children: [
                                  Icon(Icons.notifications_outlined, size: 20),
                                  SizedBox(width: 12),
                                  Text('Notifications'),
                                ],
                              ),
                            ),
                            const PopupMenuItem(
                              value: 'leave',
                              child: Row(
                                children: [
                                  Icon(Icons.exit_to_app, size: 20),
                                  SizedBox(width: 12),
                                  Text('Leave Group'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      isCompact ? 16 : 24,
                      0,
                      isCompact ? 16 : 24,
                      20,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: Container(
                                width: isCompact ? 80 : 100,
                                height: isCompact ? 80 : 100,
                                decoration: BoxDecoration(
                                  color: colorScheme.primaryContainer,
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withAlpha(15),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Stack(
                                  children: [
                                    Icon(
                                      Icons.group_rounded,
                                      color: colorScheme.onPrimaryContainer,
                                      size: isCompact ? 40 : 50,
                                    ),
                                    Positioned.fill(
                                      child: AsyncImage(
                                        url:
                                            "https://picsum.photos/500/200?group=${widget.groupId}",
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    group.name,
                                    style: theme.textTheme.headlineSmall
                                        ?.copyWith(
                                          fontWeight: FontWeight.bold,
                                          color: colorScheme.onSurface,
                                          height: 1.2,
                                        ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: colorScheme.secondaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      group.type.displayName,
                                      style: theme.textTheme.bodySmall
                                          ?.copyWith(
                                            color: colorScheme
                                                .onSecondaryContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 16,
                                    runSpacing: 4,
                                    children: [
                                      _buildStat(
                                        context,
                                        icon: Icons.people_outline,
                                        label:
                                            '${group.memberCount}/${group.memberLimit} members',
                                      ),
                                      if (group.categories.isNotEmpty)
                                        _buildStat(
                                          context,
                                          icon: Icons.label_outline,
                                          label:
                                              '${group.categories.length} categories',
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (group.categories.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: group.categories.map((category) {
                              return Chip(
                                label: Text(
                                  category.name,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                ),
                                backgroundColor: colorScheme.secondaryContainer,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              );
                            }).toList(),
                          ),
                        ],
                        const SizedBox(height: 16),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildActionButton(
                                context,
                                icon: Icons.calendar_today_rounded,
                                label: 'Calendar',
                                onPressed: () {},
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(
                                context,
                                icon: Icons.message_rounded,
                                label: 'Chat',
                                onPressed: () {},
                              ),
                              const SizedBox(width: 8),
                              _buildActionButton(
                                context,
                                icon: Icons.share_rounded,
                                label: 'Share',
                                onPressed: () {},
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              border: Border(
                bottom: BorderSide(
                  color: colorScheme.outlineVariant.withAlpha(125),
                  width: 1,
                ),
              ),
            ),
            child: Center(
              child: SegmentedButton<GroupTab>(
                segments: [
                  ButtonSegment(
                    value: GroupTab.chat,
                    label: Text('Chat'),
                    icon: Icon(Icons.message, size: 18),
                  ),
                  ButtonSegment(
                    value: GroupTab.details,
                    label: Text('Details'),
                    icon: Icon(Icons.info_outline_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: GroupTab.members,
                    label: Text('Members'),
                    icon: Icon(Icons.people_outline_rounded, size: 18),
                  ),
                  ButtonSegment(
                    value: GroupTab.settings,
                    label: Text('Settings'),
                    icon: Icon(Icons.settings_outlined, size: 18),
                  ),
                ],
                selected: {_currentTab},
                onSelectionChanged: (Set<GroupTab> newSelection) {
                  setState(() {
                    _currentTab = newSelection.first;
                  });
                },
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return colorScheme.secondaryContainer;
                    }
                    return Colors.transparent;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.selected)) {
                      return colorScheme.onSecondaryContainer;
                    }
                    return colorScheme.onSurfaceVariant;
                  }),
                ),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildTabContent(group),
            ),
          ),
        ],
      ),
      floatingActionButton: _currentTab == GroupTab.members
          ? FloatingActionButton.extended(
              onPressed: () {},
              icon: const Icon(Icons.person_add),
              label: const Text('Add Member'),
              backgroundColor: colorScheme.primaryContainer,
              foregroundColor: colorScheme.onPrimaryContainer,
            )
          : null,
    );
  }

  Widget _buildStat(
    BuildContext context, {
    required IconData icon,
    required String label,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w500,
              ),
        ),
      ],
    );
  }

  void _handleInviteMember() {}
  
  Widget _buildActionButton(
    BuildContext context, {
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    final colorScheme = Theme.of(context).colorScheme;

    return Material(
      color: colorScheme.secondaryContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: colorScheme.onSecondaryContainer),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: colorScheme.onSecondaryContainer,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent(Group group) {
    return switch (_currentTab) {
      GroupTab.chat => ChatTab(group: group, controller: _chatController),
      GroupTab.details => DetailsTab(group: group),
      GroupTab.members => MembersTab(
          group: group,
          onAddMember: _handleInviteMember,
        ),
      GroupTab.settings => SettingsTab(
          group: group,
          onGroupUpdated: _loadGroup,
        ),
    };
  }
}