import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/models.dart';

class UserNotifier extends ChangeNotifier {
  UserModel? _user;

  UserNotifier(this._user);

  UserModel? get user => _user;

  void setUser(UserModel? user) {
    _user = user;
    notifyListeners();
  }

  void updateUser(UserModel Function(UserModel) updater) {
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