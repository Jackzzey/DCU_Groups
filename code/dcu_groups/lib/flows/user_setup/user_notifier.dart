import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/user.dart';

class UserNotifier extends ChangeNotifier {
  User? _user;

  UserNotifier(this._user);

  User? get user => _user;

  void setUser(User? user) {
    _user = user;
    notifyListeners();
  }

  void updateUser(User Function(User) updater) {
    if (_user != null) {
      _user = updater(_user!);
      notifyListeners();
    }
  }

  void clear() {
    _user = null;
    notifyListeners();
  }
}