import 'package:dcu_groups/components/async_image.dart';
import 'package:dcu_groups/flows/group_setup/group_setup_flow.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/db_group.dart';
import 'package:dcu_groups/services/db/db.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:dcu_groups/screens/group/tabs/barrel.dart';

class GroupScreen extends StatefulWidget {
  final String groupId;
  const GroupScreen({super.key, required this.groupId});

  @override
  State<GroupScreen> createState() => _GroupScreenState();
}

enum GroupTab {
  chat(label: 'Chat', icon: Icons.message),
  calendar(label: 'Calendar', icon: Icons.calendar_today),
  details(label: 'Details', icon: Icons.info_outline_rounded),
  members(label: 'Members', icon: Icons.people_outline_rounded),
  requests(label: 'Requests', icon: Icons.person_add_outlined),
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
  bool _isMember = true;

  @override
  void initState() {
    super.initState();
    _loadGroup();
  }

  Future<void> _loadGroup() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _isMember = true;
    });

    try {
      final groupId = int.parse(widget.groupId);
      final group = await GroupDatabase.getGroup(groupId);

      if (mounted) {
        final currentUserId = Auth.serverUser?.firebaseUid;
        final isMember = group != null &&
            (currentUserId == null ||
                group.members.any((m) => m.userId == currentUserId));
        setState(() {
          _group = group;
          _isMember = isMember;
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

    if (_error != null) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.error_outline, size: 64, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(_error!),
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

    if (_group == null || !_isMember) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.group_off_outlined,
                size: 72,
                color: colorScheme.outline,
              ),
              const SizedBox(height: 20),
              Text(
                'You are not in this group',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Join or request access to view group content.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: () => context.pop(),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Go Back'),
              ),
            ],
          ),
        ),
      );
    }

    final group = _group!;
    final isAcademic = group.type == GroupType.academic;

    final tabs = [
      GroupTab.chat,
      GroupTab.calendar,
      GroupTab.details,
      GroupTab.members,
      if (!isAcademic) GroupTab.requests,
      if (!isAcademic) GroupTab.settings,
    ];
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
                                _handleEditGroup();
                              case 'notifications':
                                break;
                              case 'leave':
                                _handleLeaveGroup();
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
                                icon: Icons.share_rounded,
                                label: 'Share',
                                onPressed: _handleShare,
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
            padding: EdgeInsets.symmetric(
              horizontal: 16,
              vertical: isCompact ? 8 : 16,
            ),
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
                segments: tabs
                    .map(
                      (tab) => ButtonSegment(
                        value: tab,
                        label: isCompact ? null : Text(tab.label),
                        icon: Icon(tab.icon, size: 18),
                      ),
                    )
                    .toList(),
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
              onPressed: _handleInviteMember,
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

  Future<void> _handleLeaveGroup() async {
    final group = _group;
    if (group?.id == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Leave Group'),
        content: const Text('Are you sure you want to leave this group?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      final success = await GroupDatabase.leaveGroup(group!.id!);
      if (mounted) {
        if (success) {
          context.pop();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to leave group')),
          );
        }
      }
    }
  }

  Future<void> _handleEditGroup() async {
    final group = _group;
    if (group == null) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => GroupSetupFlow(group: group, onComplete: _loadGroup),
      ),
    );
  }

  Future<void> _handleInviteMember() async {
    final groupId = _group?.id;
    if (groupId == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => _AddMemberSheet(
        groupId: groupId,
        onMemberAdded: _loadGroup,
      ),
    );
  }

  Future<void> _handleShare() async {
    final group = _group;
    if (group == null) return;
    final link = 'dcu-groups.eu/group/${group.id}';
    await Clipboard.setData(ClipboardData(text: link));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Group link copied to clipboard')),
      );
    }
  }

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
      GroupTab.calendar => CalendarTab(group: group),
      GroupTab.details => DetailsTab(group: group),
      GroupTab.members => MembersTab(
        group: group,
        onAddMember: _handleInviteMember,
      ),
      GroupTab.requests => RequestsTab(group: group),
      GroupTab.settings => SettingsTab(
        group: group,
        onGroupUpdated: _loadGroup,
      ),
    };
  }
}

class _AddMemberSheet extends StatefulWidget {
  final int groupId;
  final VoidCallback onMemberAdded;

  const _AddMemberSheet({required this.groupId, required this.onMemberAdded});

  @override
  State<_AddMemberSheet> createState() => _AddMemberSheetState();
}

class _AddMemberSheetState extends State<_AddMemberSheet> {
  final TextEditingController _controller = TextEditingController();
  List<UserSearch> _results = [];
  bool _isSearching = false;
  String? _addingUid;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isSearching = true);
    try {
      final raw = await DB.users.searchUsers(query.trim());
      if (mounted) {
        setState(() {
          _results = raw.map((j) => UserSearch.fromJson(j)).toList();
          _isSearching = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  Future<void> _addMember(UserSearch user) async {
    setState(() => _addingUid = user.firebaseUid);
    final success = await GroupDatabase.addMemberToGroup(
      groupId: widget.groupId,
      userId: user.firebaseUid,
    );
    if (mounted) {
      setState(() => _addingUid = null);
      if (success) {
        widget.onMemberAdded();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('${user.displayName} added to group')),
        );
        setState(() => _results.removeWhere((u) => u.firebaseUid == user.firebaseUid));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to add member')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Add Member', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          TextField(
            controller: _controller,
            autofocus: true,
            decoration: InputDecoration(
              hintText: 'Search by name...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: _search,
          ),
          const SizedBox(height: 8),
          if (_isSearching)
            const Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 300),
              child: ListView.builder(
                shrinkWrap: true,
                itemCount: _results.length,
                itemBuilder: (context, index) {
                  final user = _results[index];
                  return ListTile(
                    leading: CircleAvatar(
                      backgroundColor: colorScheme.primaryContainer,
                      child: Text(
                        user.displayName.isNotEmpty ? user.displayName[0].toUpperCase() : '?',
                        style: TextStyle(color: colorScheme.onPrimaryContainer),
                      ),
                    ),
                    title: Text(user.displayName),
                    trailing: _addingUid == user.firebaseUid
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : IconButton(
                            icon: const Icon(Icons.person_add),
                            onPressed: () => _addMember(user),
                          ),
                  );
                },
              ),
            ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
