import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/group.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';

class AddMembersStep extends StatefulWidget {
  final Group group;
  final GroupNotifier notifier;
  final VoidCallback onNext;
  final bool isEditMode;

  const AddMembersStep({
    super.key,
    required this.group,
    required this.notifier,
    required this.onNext,
    this.isEditMode = false,
  });

  @override
  State<AddMembersStep> createState() => _AddMembersStepState();
}

class _AddMembersStepState extends State<AddMembersStep> {
  final TextEditingController _searchController = TextEditingController();
  List<UserSearch> _searchResults = [];
  bool _isSearching = false;
  final bool _isSubmitting = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchUsers(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _searchResults = []);
      return;
    }

    setState(() => _isSearching = true);

    try {
      final idToken = await Auth.getIdToken();
      final currentUser = Auth.serverUser;

      final response = await Server.instance.get<List<dynamic>>(
        '/api/users/search/?q=$query',
        headers: {'Authorization': 'Bearer $idToken'},
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        final existingMemberIds = widget.group.members
            .map((m) => m.userId)
            .toSet();

        setState(() {
          _searchResults = response.data!
              .map((json) => UserSearch.fromJson(json))
              .where(
                (u) =>
                    !widget.notifier.tempSelectedUsers.any(
                      (s) => s.firebaseUid == u.firebaseUid,
                    ) &&
                    !existingMemberIds.contains(u.firebaseUid) &&
                    u.firebaseUid != currentUser?.firebaseUid,
              )
              .toList();
        });
      }
    } catch (e) {
      debugPrint('Error searching users: $e');
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  void _handleUserToggle(UserSearch user) {
    final isAlreadySelected = widget.notifier.tempSelectedUsers.any(
      (u) => u.firebaseUid == user.firebaseUid,
    );

    if (isAlreadySelected) {
      widget.notifier.removeTempMember(user);
    } else {
      widget.notifier.addTempMember(user);
      setState(() {
        _searchResults.removeWhere((u) => u.firebaseUid == user.firebaseUid);
      });
    }
  }

  void _removeExistingMember(Membership member) {
    if (member.isLeader) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot remove the group leader'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Member'),
        content: Text(
          'Are you sure you want to remove ${member.userDisplayName} from this group?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              widget.notifier.removeMember(member.userId);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
  }

  String _getInitials(String? displayName) {
    if (displayName == null || displayName.isEmpty) return '?';
    final names = displayName.trim().split(' ');
    if (names.length >= 2) {
      return '${names[0][0]}${names[1][0]}'.toUpperCase();
    }
    return displayName[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListenableBuilder(
      listenable: widget.notifier,
      builder: (context, _) {
        final selectedUsers = widget.notifier.tempSelectedUsers;
        final existingMembers = widget.group.members;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.isEditMode ? 'Manage Members' : 'Add Members',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.isEditMode
                  ? 'Add or remove members from "${widget.group.name}"'
                  : 'Search for students to add to "${widget.group.name}"',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withAlpha(180),
              ),
            ),
            const SizedBox(height: 24),

            if (widget.isEditMode && existingMembers.isNotEmpty) ...[
              Text(
                'Current Members (${existingMembers.length}):',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                constraints: const BoxConstraints(maxHeight: 150),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: existingMembers.length,
                  itemBuilder: (context, index) {
                    final member = existingMembers[index];
                    return ListTile(
                      dense: true,
                      leading: CircleAvatar(
                        backgroundColor: colors.primaryContainer,
                        radius: 16,
                        child: Text(
                          _getInitials(member.userDisplayName),
                          style: TextStyle(
                            fontSize: 12,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                      ),
                      title: Text(member.userDisplayName),
                      subtitle: Text(member.role),
                      trailing: member.isLeader
                          ? Icon(Icons.star, color: colors.primary, size: 20)
                          : IconButton(
                              icon: Icon(
                                Icons.remove_circle_outline,
                                color: colors.error,
                              ),
                              onPressed: () => _removeExistingMember(member),
                              iconSize: 20,
                            ),
                    );
                  },
                ),
              ),
              const Divider(height: 32),
            ],

            TextField(
              controller: _searchController,
              onChanged: _searchUsers,
              decoration: InputDecoration(
                labelText: 'Find students',
                hintText: 'Enter name',
                helperText: widget.isEditMode
                    ? 'Search for students to add to the group'
                    : 'You can search for any student registered on the platform',
                prefixIcon: const Icon(Icons.person_search),
                suffixIcon: _isSearching
                    ? const Padding(
                        padding: EdgeInsets.all(12.0),
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (selectedUsers.isNotEmpty) ...[
              Text(
                'Selected to add (${selectedUsers.length}):',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: selectedUsers
                    .map(
                      (user) => InputChip(
                        label: Text(user.displayName),
                        onDeleted: () => _handleUserToggle(user),
                        deleteIconColor: colors.error,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],

            Expanded(
              child: _searchController.text.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_search,
                            size: 64,
                            color: colors.outline.withAlpha(100),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            widget.isEditMode
                                ? 'Search to add more members'
                                : 'Search for students to add',
                            style: TextStyle(
                              color: colors.onSurface.withAlpha(150),
                            ),
                          ),
                        ],
                      ),
                    )
                  : _isSearching
                  ? const Center(child: CircularProgressIndicator())
                  : _searchResults.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 48,
                            color: colors.outline,
                          ),
                          const SizedBox(height: 16),
                          const Text('No students match your search'),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _searchResults.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final user = _searchResults[index];
                        return ListTile(
                          leading: CircleAvatar(
                            child: Text(_getInitials(user.displayName)),
                          ),
                          title: Text(user.displayName),
                          subtitle: const Text('Student'),
                          trailing: TextButton.icon(
                            onPressed: () => _handleUserToggle(user),
                            icon: const Icon(Icons.add),
                            label: const Text('Add'),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : widget.onNext,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  widget.isEditMode
                      ? 'Review Changes'
                      : 'Review & Create Group',
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
