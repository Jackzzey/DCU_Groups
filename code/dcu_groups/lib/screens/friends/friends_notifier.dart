import 'package:dcu_groups/services/db/db.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/foundation.dart';

class FriendsNotifier extends ChangeNotifier {
  List<Friend> _friends = [];
  List<FriendRequest> _receivedRequests = [];
  List<FriendRequest> _sentRequests = [];
  bool _isLoading = false;

  List<Friend> get friends => List.unmodifiable(_friends);
  List<FriendRequest> get receivedRequests =>
      List.unmodifiable(_receivedRequests);
  List<FriendRequest> get sentRequests => List.unmodifiable(_sentRequests);
  bool get isLoading => _isLoading;

  Future<void> loadFriends() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await DB.friends.getFriends();
      _friends = data.map((json) => Friend.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error loading friends: $e');
      _friends = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadReceivedRequests() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await DB.friends.getReceivedFriendRequests();
      _receivedRequests =
          data.map((json) => FriendRequest.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error loading received requests: $e');
      _receivedRequests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadSentRequests() async {
    try {
      _isLoading = true;
      notifyListeners();

      final data = await DB.friends.getSentFriendRequests();
      _sentRequests = data.map((json) => FriendRequest.fromJson(json)).toList();
    } catch (e) {
      debugPrint('Error loading sent requests: $e');
      _sentRequests = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadAll() async {
    await Future.wait([
      loadFriends(),
      loadReceivedRequests(),
      loadSentRequests(),
    ]);
  }

  Future<bool> removeFriend(String friendUid) async {
    try {
      final success = await DB.friends.removeFriend(friendUid);
      if (success) {
        _friends.removeWhere((f) => f.firebaseUid == friendUid);
        notifyListeners();
      }
      return success;
    } catch (e) {
      debugPrint('Error removing friend: $e');
      return false;
    }
  }

  Future<bool> acceptRequest(int requestId) async {
    try {
      final success = await DB.friends.acceptFriendRequest(requestId);
      if (success) {
        _receivedRequests.removeWhere((r) => r.id == requestId);
        await loadFriends();
        notifyListeners();
      }
      return success;
    } catch (e) {
      debugPrint('Error accepting request: $e');
      return false;
    }
  }

  Future<bool> rejectRequest(int requestId) async {
    try {
      final success = await DB.friends.rejectFriendRequest(requestId);
      if (success) {
        _receivedRequests.removeWhere((r) => r.id == requestId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      debugPrint('Error rejecting request: $e');
      return false;
    }
  }

  Future<bool> cancelRequest(int requestId) async {
    try {
      final success = await DB.friends.cancelFriendRequest(requestId);
      if (success) {
        _sentRequests.removeWhere((r) => r.id == requestId);
        notifyListeners();
      }
      return success;
    } catch (e) {
      debugPrint('Error cancelling request: $e');
      return false;
    }
  }

  Future<Map<String, dynamic>?> sendRequest(String toUserUid) async {
    try {
      final result = await DB.friends.sendFriendRequest(toUserUid);
      if (result != null) {
        await loadSentRequests();
      }
      return result;
    } catch (e) {
      debugPrint('Error sending request: $e');
      return null;
    }
  }
}
