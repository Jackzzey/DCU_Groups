import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/user.dart';

class UserNotifier extends ChangeNotifier {
  User? _user;

  UserNotifier(this._user);

  User? get user => _user;

  void setUser(User? u) {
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
