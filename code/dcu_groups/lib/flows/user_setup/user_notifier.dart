import 'package:flutter/foundation.dart';
import 'package:dcu_groups/models/user.dart';

class UserNotifier extends ChangeNotifier {
  User _user;

  UserNotifier(this._user);

  User get user => _user;

  set user(User u) {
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
    _user = _user.copyWith(
      displayName: displayName ?? _user.displayName,
      age: age ?? _user.age,
      pronouns: pronouns ?? _user.pronouns,
      academic: academic ?? _user.academic,
      study: study ?? _user.study,
      groupDynamic: groupDynamic ?? _user.groupDynamic,
      bio: bio ?? _user.bio,
    );
    notifyListeners();
  }
}
