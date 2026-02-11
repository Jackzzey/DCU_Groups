import 'dart:developer' as dev;

enum StudyStyle { solo, group, mixed }

enum Weekday { mon, tue, wed, thu, fri, sat, sun }

class Course {
  final String code;
  final String name;
  final String semester;

  const Course({
    required this.code,
    required this.name,
    required this.semester,
  });

  Map<String, dynamic> toJson() {
    final data = {'code': code, 'name': name, 'semester': semester};
    dev.log('Course toJson: $data', name: 'UserSetup');
    return data;
  }

  factory Course.fromJson(Map<String, dynamic> json) {
    final course = Course(
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      semester: json['semester'] ?? '',
    );
    dev.log('Course fromJson: $json => $course', name: 'UserSetup');
    return course;
  }
}

class Assignment {
  final int id;
  final String name;
  final DateTime? dueDate;
  final int courseId;

  const Assignment({
    required this.id,
    required this.name,
    required this.courseId,
    this.dueDate,
  });

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
      'courseId': courseId,
      'dueDate': dueDate?.toIso8601String(),
    };
    dev.log('Assignment toJson: $data', name: 'UserSetup');
    return data;
  }

  factory Assignment.fromJson(Map<String, dynamic> json) {
    final assignment = Assignment(
      id: json['id'] ?? 0,
      name: json['name'] ?? '',
      courseId: json['courseId'] ?? 0,
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'])
          : null,
    );

    dev.log('Assignment fromJson: $json => $assignment', name: 'UserSetup');
    return assignment;
  }
}

class AcademicProfile {
  final int? moodleId;
  final String degree;
  final int year;
  final List<Course> courses;

  const AcademicProfile({
    this.moodleId,
    required this.degree,
    required this.year,
    this.courses = const [],
  });

  Map<String, dynamic> toJson() {
    final data = {
      "moodle_id": moodleId,
      'degree': degree,
      'year': year,
      'courses': courses.map((c) => c.toJson()).toList(),
    };
    dev.log('AcademicProfile toJson: $data', name: 'UserSetup');
    return data;
  }

  factory AcademicProfile.fromJson(Map<String, dynamic> json) {
    final profile = AcademicProfile(
      moodleId: json['moodle_id'],
      degree: json['degree'] ?? '',
      year: json['year'] ?? 1,
      courses:
          (json['courses'] as List<dynamic>?)
              ?.map((e) => Course.fromJson(e))
              .toList() ??
          [],
    );
    dev.log('AcademicProfile fromJson: $json => $profile', name: 'UserSetup');
    return profile;
  }

  AcademicProfile copyWith({
    Object? moodleId = _sentinel,
    String? degree,
    int? year,
    List<Course>? courses,
  }) {
    return AcademicProfile(
      moodleId: moodleId == _sentinel ? this.moodleId : moodleId as int?,
      degree: degree ?? this.degree,
      year: year ?? this.year,
      courses: courses ?? this.courses,
    );
  }

  static const _sentinel = Object();
}

class TimeRange {
  final int startHour;
  final int endHour;

  const TimeRange({required this.startHour, required this.endHour})
    : assert(startHour >= 0 && startHour < 24),
      assert(endHour > 0 && endHour <= 24),
      assert(startHour < endHour);

  Map<String, dynamic> toJson() {
    final data = {'start_time': startHour, 'end_time': endHour};
    dev.log('TimeRange toJson: $data', name: 'UserSetup');
    return data;
  }

  factory TimeRange.fromJson(Map<String, dynamic> json) {
    int parseHour(dynamic value) {
      if (value is int) return value;
      if (value is String) return int.parse(value.split(':')[0]);
      return 0;
    }

    final range = TimeRange(
      startHour: parseHour(json['start_time']),
      endHour: parseHour(json['end_time']),
    );
    dev.log('TimeRange fromJson: $json => $range', name: 'UserSetup');
    return range;
  }
}

class Availability {
  final List<Weekday> days;
  final TimeRange timeRange;

  const Availability({required this.days, required this.timeRange});

  Map<String, dynamic> toJson() {
    final data = {
      'days': days.map((d) => d.name).toList(),
      'time_range': timeRange.toJson(),
    };
    dev.log('Availability toJson: $data', name: 'UserSetup');
    return data;
  }

  factory Availability.fromJson(Map<String, dynamic> json) {
    final availability = Availability(
      days:
          (json['days'] as List<dynamic>?)?.map((d) {
            if (d is String) {
              return Weekday.values.firstWhere(
                (e) => e.name == d,
                orElse: () => Weekday.mon,
              );
            }
            return Weekday.mon;
          }).toList() ??
          [],
      timeRange: TimeRange.fromJson(json['time_range'] ?? {}),
    );
    dev.log('Availability fromJson: $json => $availability', name: 'UserSetup');
    return availability;
  }
}

class StudyProfile {
  final StudyStyle style;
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
  });

  Map<String, dynamic> toJson() {
    final data = {
      'style': style.name,
      'focus': focus,
      'collaboration': collaboration,
      'urgency': urgency,
      'availability': availability.toJson(),
    };
    dev.log('StudyProfile toJson: $data', name: 'UserSetup');
    return data;
  }

  factory StudyProfile.fromJson(Map<String, dynamic> json) {
    final profile = StudyProfile(
      style: StudyStyle.values.firstWhere(
        (e) => e.name == json['style'],
        orElse: () => StudyStyle.mixed,
      ),
      focus: (json['focus'] as num?)?.toDouble() ?? 0.0,
      collaboration: (json['collaboration'] as num?)?.toDouble() ?? 0.0,
      urgency: (json['urgency'] as num?)?.toDouble() ?? 0.0,
      availability: Availability.fromJson(json['availability'] ?? {}),
    );
    dev.log('StudyProfile fromJson: $json => $profile', name: 'UserSetup');
    return profile;
  }
}

class GroupRoleProfile {
  final double leadership;
  final double collaboration;
  final double creativity;
  final double reliability;

  const GroupRoleProfile({
    required this.leadership,
    required this.collaboration,
    required this.creativity,
    required this.reliability,
  });

  Map<String, dynamic> toJson() {
    final data = {
      'leadership': leadership,
      'collaboration': collaboration,
      'creativity': creativity,
      'reliability': reliability,
    };
    dev.log('GroupRoleProfile toJson: $data', name: 'UserSetup');
    return data;
  }

  factory GroupRoleProfile.fromJson(Map<String, dynamic> json) {
    final profile = GroupRoleProfile(
      leadership: (json['leadership'] as num?)?.toDouble() ?? 0.0,
      collaboration: (json['collaboration'] as num?)?.toDouble() ?? 0.0,
      creativity: (json['creativity'] as num?)?.toDouble() ?? 0.0,
      reliability: (json['reliability'] as num?)?.toDouble() ?? 0.0,
    );
    dev.log('GroupRoleProfile fromJson: $json => $profile', name: 'UserSetup');
    return profile;
  }
}

class UserModel {
  String firebaseUid;
  String displayName;
  int? age;
  AcademicProfile academic;
  StudyProfile study;
  GroupRoleProfile groupDynamic;
  String? bio;
  String? pronouns;
  DateTime createdAt;

  UserModel({
    required this.firebaseUid,
    required this.displayName,
    required this.age,
    required this.academic,
    required this.study,
    required this.groupDynamic,
    this.bio,
    this.pronouns,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'firebase_uid': firebaseUid,
      'display_name': displayName,
      'age': age,
      'pronouns': pronouns,
      'bio': bio,
      'academic_profile': academic.toJson(),
      'study_profile': study.toJson(),
      'group_role_profile': groupDynamic.toJson(),
    };
    dev.log('User toJson: $data', name: 'UserSetup');
    return data;
  }

  UserModel copyWith({
    String? firebaseUid,
    String? displayName,
    int? age,
    AcademicProfile? academic,
    StudyProfile? study,
    GroupRoleProfile? groupDynamic,
    String? bio,
    String? pronouns,
    DateTime? createdAt,
  }) {
    return UserModel(
      firebaseUid: firebaseUid ?? this.firebaseUid,
      displayName: displayName ?? this.displayName,
      age: age ?? this.age,
      academic: academic ?? this.academic,
      study: study ?? this.study,
      groupDynamic: groupDynamic ?? this.groupDynamic,
      bio: bio ?? this.bio,
      pronouns: pronouns ?? this.pronouns,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final user = UserModel(
      firebaseUid: json['firebase_uid']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      age: json['age'] as int?,
      pronouns: json['pronouns']?.toString(),
      bio: json['bio']?.toString(),
      academic: AcademicProfile.fromJson(json['academic_profile'] ?? {}),
      study: StudyProfile.fromJson(json['study_profile'] ?? {}),
      groupDynamic: GroupRoleProfile.fromJson(json['group_role_profile'] ?? {}),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
    dev.log('User fromJson: $json => $user', name: 'UserSetup');
    return user;
  }
}

class UserSearch {
  final String firebaseUid;
  final String displayName;

  UserSearch({required this.firebaseUid, required this.displayName});

  factory UserSearch.fromJson(Map<String, dynamic> json) {
    return UserSearch(
      firebaseUid: json['firebase_uid']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? 'Anonymous',
    );
  }
}
