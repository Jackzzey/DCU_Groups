import 'dart:async';
import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/screens/friends/components/friend_list_item.dart';
import 'package:dcu_groups/screens/friends/components/friend_request_item.dart';
import 'package:dcu_groups/screens/friends/components/user_search_item.dart';
import 'package:dcu_groups/screens/friends/friends_notifier.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/db.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/material.dart';

class FriendsScreen extends StatefulWidget implements NavScreen {
  const FriendsScreen({super.key});

  @override
  final String title = "Friends";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/friends',
    navLabel: 'Friends',
    navIcon: Icons.people,
  );

  @override
  State<FriendsScreen> createState() => _FriendsScreenState();
}

enum FriendTab {
  friends(label: 'Friends', icon: Icons.people),
  received(label: 'Received', icon: Icons.person_add),
  sent(label: 'Sent', icon: Icons.outgoing_mail);

  final String label;
  final IconData icon;
  const FriendTab({required this.label, required this.icon});
}

class _FriendsScreenState extends State<FriendsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late FriendsNotifier _notifier;
  final TextEditingController _searchController = TextEditingController();
  List<UserSearch> _searchResults = [];
  bool _isSearching = false;
  Timer? _debounceTimer;
  String? _sendingRequestToUid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _notifier = FriendsNotifier();
    _loadData();
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    _tabController.dispose();
    _searchController.dispose();
    _debounceTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _notifier.loadAll();
  }

  void _onUserChanged() {
    _loadData();
  }

  void _onSearchChanged(String query) {
    _debounceTimer?.cancel();

    if (query.trim().isEmpty) {
      setState(() {
        _searchResults = [];
        _isSearching = false;
      });
      return;
    }

    setState(() => _isSearching = true);

    _debounceTimer = Timer(const Duration(milliseconds: 300), () async {
      await _performSearch(query);
    });
  }

  Future<void> _performSearch(String query) async {
    try {
      final results = await DB.users.searchUsers(query);
      final currentUser = Auth.serverUser;

      if (mounted) {
        setState(() {
          _searchResults = results
              .map((json) => UserSearch.fromJson(json))
              .where((user) {
                if (user.firebaseUid == currentUser?.firebaseUid) return false;
                if (_notifier.friends
                    .any((f) => f.firebaseUid == user.firebaseUid)) {
                  return false;
                }
                final hasPendingRequest = _notifier.sentRequests.any(
                      (r) => r.toUser == user.firebaseUid && r.isPending,
                    ) ||
                    _notifier.receivedRequests.any(
                      (r) => r.fromUser == user.firebaseUid && r.isPending,
                    );
                return !hasPendingRequest;
              })
              .toList();
          _isSearching = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSearching = false);
        _showSnackBar('Error searching users: $e', isError: true);
      }
    }
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
      ),
    );
  }

  Future<void> _sendFriendRequest(UserSearch user) async {
    setState(() => _sendingRequestToUid = user.firebaseUid);

    final result = await _notifier.sendRequest(user.firebaseUid);

    if (mounted) {
      setState(() {
        _sendingRequestToUid = null;
        if (result != null) {
          _searchResults.removeWhere((u) => u.firebaseUid == user.firebaseUid);
        }
      });

      if (result != null) {
        _showSnackBar('Friend request sent to ${user.displayName}');
      } else {
        _showSnackBar('Failed to send friend request', isError: true);
      }
    }
  }

  Future<void> _removeFriend(Friend friend) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Friend'),
        content: Text('Remove ${friend.displayName} from your friends?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _notifier.removeFriend(friend.firebaseUid);
      if (mounted) {
        _showSnackBar(
          success
              ? '${friend.displayName} removed from friends'
              : 'Failed to remove friend',
          isError: !success,
        );
      }
    }
  }

  Future<void> _acceptRequest(FriendRequest request) async {
    final success = await _notifier.acceptRequest(request.id);
    if (mounted) {
      _showSnackBar(
        success
            ? 'You are now friends with ${request.fromUserDisplayName}'
            : 'Failed to accept request',
        isError: !success,
      );
    }
  }

  Future<void> _rejectRequest(FriendRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Request'),
        content: Text(
            'Reject friend request from ${request.fromUserDisplayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _notifier.rejectRequest(request.id);
      if (mounted) {
        _showSnackBar(
          success ? 'Friend request rejected' : 'Failed to reject request',
          isError: !success,
        );
      }
    }
  }

  Future<void> _cancelRequest(FriendRequest request) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Request'),
        content:
            Text('Cancel friend request to ${request.toUserDisplayName}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await _notifier.cancelRequest(request.id);
      if (mounted) {
        _showSnackBar(
          success ? 'Friend request cancelled' : 'Failed to cancel request',
          isError: !success,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ResponsiveScaffold(
      title: widget.title,
      showFab: false,
      body: Column(
        children: [
          _buildSearchSection(colorScheme),
          _buildTabBar(theme),
          Expanded(
            child: _buildTabBarView(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchSection(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: _onSearchChanged,
            decoration: InputDecoration(
              hintText: 'Search for users...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _isSearching
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchResults = [];
                              _isSearching = false;
                            });
                          },
                        )
                      : null,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          if (_searchResults.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outlineVariant),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: _searchResults.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final user = _searchResults[index];
                  return UserSearchItem(
                    user: user,
                    onAdd: () => _sendFriendRequest(user),
                    isLoading: _sendingRequestToUid == user.firebaseUid,
                  );
                },
              ),
            ),
          ],
          if (_searchController.text.isNotEmpty &&
              _searchResults.isEmpty &&
              !_isSearching)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Center(
                child: Column(
                  children: [
                    Icon(Icons.search_off,
                        size: 48, color: colorScheme.onSurfaceVariant),
                    const SizedBox(height: 8),
                    Text(
                      'No users found',
                      style: TextStyle(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTabBar(ThemeData theme) {
    return ListenableBuilder(
      listenable: _notifier,
      builder: (context, _) {
        return TabBar(
          controller: _tabController,
          tabs: [
            Tab(
              text: 'Friends (${_notifier.friends.length})',
              icon: const Icon(Icons.people),
            ),
            Tab(
              text: 'Received (${_notifier.receivedRequests.length})',
              icon: const Icon(Icons.person_add),
            ),
            Tab(
              text: 'Sent (${_notifier.sentRequests.length})',
              icon: const Icon(Icons.outgoing_mail),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTabBarView() {
    return ListenableBuilder(
      listenable: _notifier,
      builder: (context, _) {
        return TabBarView(
          controller: _tabController,
          children: [
            _buildFriendsTab(),
            _buildReceivedTab(),
            _buildSentTab(),
          ],
        );
      },
    );
  }

  Widget _buildFriendsTab() {
    if (_notifier.isLoading && _notifier.friends.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_notifier.friends.isEmpty) {
      return _buildEmptyState(
        icon: Icons.people_outline,
        message: 'No friends yet.\nSearch above to find people!',
      );
    }

    return RefreshIndicator(
      onRefresh: _notifier.loadFriends,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifier.friends.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final friend = _notifier.friends[index];
          return FriendListItem(
            friend: friend,
            onRemove: () => _removeFriend(friend),
          );
        },
      ),
    );
  }

  Widget _buildReceivedTab() {
    if (_notifier.isLoading && _notifier.receivedRequests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_notifier.receivedRequests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.inbox_outlined,
        message: 'No pending friend requests',
      );
    }

    return RefreshIndicator(
      onRefresh: _notifier.loadReceivedRequests,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifier.receivedRequests.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final request = _notifier.receivedRequests[index];
          return FriendRequestItem(
            request: request,
            isReceived: true,
            onAccept: () => _acceptRequest(request),
            onReject: () => _rejectRequest(request),
          );
        },
      ),
    );
  }

  Widget _buildSentTab() {
    if (_notifier.isLoading && _notifier.sentRequests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_notifier.sentRequests.isEmpty) {
      return _buildEmptyState(
        icon: Icons.send_outlined,
        message: 'No pending sent requests',
      );
    }

    return RefreshIndicator(
      onRefresh: _notifier.loadSentRequests,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _notifier.sentRequests.length,
        separatorBuilder: (context, index) => const Divider(height: 1),
        itemBuilder: (context, index) {
          final request = _notifier.sentRequests[index];
          return FriendRequestItem(
            request: request,
            isReceived: false,
            onCancel: () => _cancelRequest(request),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState({required IconData icon, required String message}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 64, color: colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
