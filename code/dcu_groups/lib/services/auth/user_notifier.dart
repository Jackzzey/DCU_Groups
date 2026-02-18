import 'package:flutter/foundation.dart' hide Category;
import 'package:dcu_groups/services/db/models/models.dart';

class UserNotifier extends ChangeNotifier {
  UserModel? _user;
  
  UserNotifier(this._user);
  
  UserModel? get user => _user;
  
  void setUser(UserModel? u) {
    _user = u;
    notifyListeners();
  }
  
  void update({
    String? displayName,
    int? age,
    String? pronouns,
    String? bio,
    Object? moodleId = _sentinel,
    String? degree,
    Object? year = _sentinel,
    List<Category>? interests,
    List<Friend>? friends,
    StudyProfile? study,
    GroupRoleProfile? groupDynamic,
  }) {
    if (_user == null) return;
    
    _user = _user!.copyWith(
      displayName: displayName,
      age: age,
      pronouns: pronouns,
      bio: bio,
      moodleId: moodleId == _sentinel ? _user!.moodleId : moodleId as int?,
      degree: degree,
      year: year == _sentinel ? _user!.year : year as int?,
      interests: interests,
      friends: friends,
      study: study,
      groupDynamic: groupDynamic,
    );
    notifyListeners();
  }
  
  void updateAcademicInfo({
    int? moodleId,
    String? degree,
    int? year,
  }) {
    if (_user == null) return;
    
    _user = _user!.copyWith(
      moodleId: moodleId,
      degree: degree,
      year: year,
    );
    notifyListeners();
  }
  
  void addInterest(Category category) {
    if (_user == null) return;
    
    final updatedInterests = List<Category>.from(_user!.interests);
    if (!updatedInterests.any((c) => c.id == category.id)) {
      updatedInterests.add(category);
      _user = _user!.copyWith(interests: updatedInterests);
      notifyListeners();
    }
  }
  
  void removeInterest(int categoryId) {
    if (_user == null) return;
    
    final updatedInterests = _user!.interests
        .where((c) => c.id != categoryId)
        .toList();
    _user = _user!.copyWith(interests: updatedInterests);
    notifyListeners();
  }
  
  void addFriend(Friend friend) {
    if (_user == null) return;
    
    final updatedFriends = List<Friend>.from(_user!.friends);
    if (!updatedFriends.any((f) => f.firebaseUid == friend.firebaseUid)) {
      updatedFriends.add(friend);
      _user = _user!.copyWith(friends: updatedFriends);
      notifyListeners();
    }
  }
  
  void removeFriend(String friendUid) {
    if (_user == null) return;
    
    final updatedFriends = _user!.friends
        .where((f) => f.firebaseUid != friendUid)
        .toList();
    _user = _user!.copyWith(friends: updatedFriends);
    notifyListeners();
  }
  
  void clearUser() {
    _user = null;
    notifyListeners();
  }
  
  static const _sentinel = Object();
}