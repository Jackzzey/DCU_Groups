import 'package:flutter/material.dart';
import 'package:dcu_groups/services/db/models/group.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/flows/group_setup/group_notifier.dart';

class AddMembersStep extends StatefulWidget {
  final Group group;
  final GroupNotifier notifier;
  final Function() onNext;

  const AddMembersStep({
    super.key,
    required this.group,
    required this.notifier,
    required this.onNext,
  });

  @override
  State<AddMembersStep> createState() => _AddMembersStepState();
}

class _AddMembersStepState extends State<AddMembersStep> {
  final TextEditingController _searchController = TextEditingController();
  List<UserSearch> _searchResults = [];
  bool _isSearching = false;
  bool _isSubmitting = false;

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
        setState(() {
          _searchResults = response.data!
              .map((json) => UserSearch.fromJson(json))
              .where(
                (u) =>
                    !widget.notifier.tempSelectedUsers.any(
                      (s) => s.firebaseUid == u.firebaseUid,
                    ) &&
                    u.firebaseUid != currentUser?.firebaseUid,
              )
              .toList();
        });
      }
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

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Add Members',
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Search for students to add to "${widget.group.name}"',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurface.withAlpha(180),
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _searchController,
              onChanged: _searchUsers,
              decoration: InputDecoration(
                labelText: 'Find students',
                hintText: 'Enter name',
                helperText:
                    'You can search for any student registered on the platform',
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
                'Selected to invite (${selectedUsers.length}):',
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
                            'Search for students to add',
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
                onPressed: _isSubmitting
                    ? null
                    : () async {
                        setState(() => _isSubmitting = true);
                        await widget.onNext();
                        if (mounted) setState(() => _isSubmitting = false);
                      },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isSubmitting
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Review & Create Group'),
              ),
            ),
          ],
        );
      },
    );
  }
}
