import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/user.dart';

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
    AcademicProfile? academic,
    StudyProfile? study,
    GroupRoleProfile? groupDynamic,
    String? bio,
  }) {
    if (_user == null) return;

    _user = _user!.copyWith(
      displayName: displayName,
      age: age,
      pronouns: pronouns,
      academic: academic,
      study: study,
      groupDynamic: groupDynamic,
      bio: bio,
    );
    notifyListeners();
  }
}
