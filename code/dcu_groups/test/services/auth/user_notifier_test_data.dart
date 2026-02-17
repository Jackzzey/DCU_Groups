import 'package:dcu_groups/services/db/models/models_user.dart';

StudyProfile createMockStudyProfile({StudyStyle? style, double? focus}) {
  return StudyProfile(
    style: style ?? StudyStyle.mixed,
    focus: focus ?? 0.8,
    collaboration: 0.5,
    urgency: 0.3,
    availability: const Availability(
      days: [Weekday.mon, Weekday.wed, Weekday.fri],
      timeRange: TimeRange(startHour: 9, endHour: 17),
    ),
  );
}

GroupRoleProfile createMockGroupRoleProfile({
  double? leadership,
  double? reliability,
}) {
  return GroupRoleProfile(
    leadership: leadership ?? 0.7,
    collaboration: 0.9,
    creativity: 0.6,
    reliability: reliability ?? 1.0,
  );
}

UserModel createTestUser({
  String? uid,
  String? name,
  int? age,
  String? bio,
  int? moodleId,
  String? degree,
  int? year,
  List<Category>? interests,
  List<Friend>? friends,
  StudyProfile? study,
  GroupRoleProfile? groupDynamic,
}) {
  return UserModel(
    firebaseUid: uid ?? 'fake-firebase-uid-001',
    displayName: name ?? 'Test Student',
    age: age ?? 20,
    bio: bio ?? 'Default test bio for DCU Groups.',
    pronouns: 'He/Him',
    moodleId: moodleId ?? 101,
    degree: degree ?? 'Enterprise Computing',
    year: year ?? 3,
    interests: interests ?? [],
    friends: friends ?? [],
    study: study ?? createMockStudyProfile(),
    groupDynamic: groupDynamic ?? createMockGroupRoleProfile(),
    createdAt: DateTime(2024, 1, 1),
  );
}
