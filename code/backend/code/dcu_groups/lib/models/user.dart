// may be pulled from loop
class Course {
  final String code;
  final String name;
  final String semester;

  const Course({
    required this.code,
    required this.name,
    required this.semester,
  });
}

class AcademicProfile {
  final String degree;
  final int year;
  final List<Course> courses;

  const AcademicProfile({
    required this.degree,
    required this.year,
    this.courses = const [],
  });
}

enum StudyStyle { solo, group, mixed }

class Availability {
  final List<Weekday> days;
  final TimeRange time;

  const Availability({required this.days, required this.time});
}

enum Weekday { mon, tue, wed, thu, fri, sat, sun }

class TimeRange {
  final int startHour; // 0–23
  final int endHour; // 1–24

  const TimeRange({required this.startHour, required this.endHour})
    : assert(startHour >= 0 && startHour < 24),
      assert(endHour > 0 && endHour <= 24),
      assert(startHour < endHour);
}

class StudyProfile {
  final StudyStyle style;

  /// Normalized values 0–1
  final double focus;
  final double collaboration;
  final double urgency;

  final Availability availability;

  const StudyProfile({
    required this.style,
    required this.focus,
    required this.collaboration,
    required this.urgency,
    required this.availability,
  }) : assert(focus >= 0 && focus <= 1),
       assert(collaboration >= 0 && collaboration <= 1),
       assert(urgency >= 0 && urgency <= 1);
}

class GroupRoleProfile {
  /// 0 - 1 scale for all traits
  final double leadership;     // takes initiative vs supports others
  final double collaboration;  // works well in teams vs prefers solo
  final double creativity;     // generates ideas vs follows existing plans
  final double reliability;    // consistent vs flexible/adaptable

  const GroupRoleProfile({
    required this.leadership,
    required this.collaboration,
    required this.creativity,
    required this.reliability,
  })  : assert(leadership >= 0 && leadership <= 1),
        assert(collaboration >= 0 && collaboration <= 1),
        assert(creativity >= 0 && creativity <= 1),
        assert(reliability >= 0 && reliability <= 1);

  /// Optional: convenience method to copy with changes
  GroupRoleProfile copyWith({
    double? leadership,
    double? collaboration,
    double? creativity,
    double? reliability,
  }) {
    return GroupRoleProfile(
      leadership: leadership ?? this.leadership,
      collaboration: collaboration ?? this.collaboration,
      creativity: creativity ?? this.creativity,
      reliability: reliability ?? this.reliability,
    );
  }
}


class User {
  final String id;

  /// Identity
  String displayName;
  int age;

  /// Academic
  AcademicProfile academic;

  /// Study
  StudyProfile study;

  /// Collaboration
  GroupRoleProfile groupDynamic;

  /// Optional
  String? bio;
  String? pronouns;

  /// Meta (other attr may be needed from DB)
  DateTime createdAt;

  User({
    required this.id,
    required this.displayName,
    required this.age,
    required this.academic,
    required this.study,
    required this.groupDynamic,
    this.bio,
    this.pronouns,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}
