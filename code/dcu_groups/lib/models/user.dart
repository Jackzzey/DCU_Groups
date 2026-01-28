import 'package:flutter/material.dart';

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

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'semester': semester,
  };

  factory Course.fromJson(Map<String, dynamic> json) {
    assert(json['code'] is String, 'Course code must be a string');
    assert(json['name'] is String, 'Course name must be a string');
    assert(json['semester'] is String, 'Course semester must be a string');

    return Course(
      code: json['code'],
      name: json['name'],
      semester: json['semester'],
    );
  }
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

  Map<String, dynamic> toJson() => {
    'degree': degree,
    'year': year,
    'courses': courses.map((c) => c.toJson()).toList(),
  };

  factory AcademicProfile.fromJson(Map<String, dynamic> json) {
    assert(json['degree'] is String, 'AcademicProfile degree must be a string');
    assert(json['year'] is int, 'AcademicProfile year must be an int');
    assert(
      json['courses'] == null || json['courses'] is List,
      'AcademicProfile courses must be a list',
    );

    return AcademicProfile(
      degree: json['degree'],
      year: json['year'],
      courses:
          (json['courses'] as List<dynamic>?)
              ?.map((e) => Course.fromJson(e))
              .toList() ??
          [],
    );
  }
}

class Availability {
  final List<Weekday> days;
  final TimeRange timeRange;

  const Availability({required this.days, required this.timeRange});

  Map<String, dynamic> toJson() => {
    'days': days.map((d) => d.name).toList(),
    'time_range': timeRange.toJson(),
  };

  factory Availability.fromJson(Map<String, dynamic> json) {
    assert(json['days'] is List, 'Availability days must be a list');
    assert(json['time_range'] is Map, 'Availability time_range must be a map');

    return Availability(
      days: (json['days'] as List<dynamic>)
          .map((d) => Weekday.values.firstWhere((e) => e.name == d))
          .toList(),
      timeRange: TimeRange.fromJson(json['time_range']),
    );
  }
}

class TimeRange {
  final int startHour; // 0–23
  final int endHour; // 1–24

  const TimeRange({required this.startHour, required this.endHour})
    : assert(startHour >= 0 && startHour < 24),
      assert(endHour > 0 && endHour <= 24),
      assert(startHour < endHour);

  Map<String, dynamic> toJson() => {
    'start_time': startHour,
    'end_time': endHour,
  };

  factory TimeRange.fromJson(Map<String, dynamic> json) {
    // assert(json['start_hour'] is int, 'TimeRange start_hour must be int');
    // assert(json['end_hour'] is int, 'TimeRange end_hour must be int');

    return TimeRange(startHour: json['start_time'], endHour: json['end_time']);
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

  Map<String, dynamic> toJson() => {
    'style': style.name,
    'focus': focus,
    'collaboration': collaboration,
    'urgency': urgency,
    'availability': availability.toJson(),
  };

  factory StudyProfile.fromJson(Map<String, dynamic> json) {
    assert(json['style'] is String, 'StudyProfile style must be a string');
    assert(json['focus'] is num, 'StudyProfile focus must be numeric');
    assert(
      json['collaboration'] is num,
      'StudyProfile collaboration must be numeric',
    );
    assert(json['urgency'] is num, 'StudyProfile urgency must be numeric');
    assert(
      json['availability'] is Map,
      'StudyProfile availability must be a map',
    );

    return StudyProfile(
      style: StudyStyle.values.firstWhere((e) => e.name == json['style']),
      focus: (json['focus'] as num).toDouble(),
      collaboration: (json['collaboration'] as num).toDouble(),
      urgency: (json['urgency'] as num).toDouble(),
      availability: Availability.fromJson(json['availability']),
    );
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

  Map<String, dynamic> toJson() => {
    'leadership': leadership,
    'collaboration': collaboration,
    'creativity': creativity,
    'reliability': reliability,
  };

  factory GroupRoleProfile.fromJson(Map<String, dynamic> json) {
    assert(
      json['leadership'] is num,
      'GroupRoleProfile leadership must be numeric',
    );
    assert(
      json['collaboration'] is num,
      'GroupRoleProfile collaboration must be numeric',
    );
    assert(
      json['creativity'] is num,
      'GroupRoleProfile creativity must be numeric',
    );
    assert(
      json['reliability'] is num,
      'GroupRoleProfile reliability must be numeric',
    );

    return GroupRoleProfile(
      leadership: (json['leadership'] as num).toDouble(),
      collaboration: (json['collaboration'] as num).toDouble(),
      creativity: (json['creativity'] as num).toDouble(),
      reliability: (json['reliability'] as num).toDouble(),
    );
  }
}

class User {
  String firebaseUid;
  String displayName;
  int age;
  AcademicProfile academic;
  StudyProfile study;
  GroupRoleProfile groupDynamic;
  String? bio;
  String? pronouns;
  DateTime createdAt;

  User({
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

  Map<String, dynamic> toJson() => {
    'firebase_uid': firebaseUid,
    'display_name': displayName,
    'age': age,
    'pronouns': pronouns,
    'bio': bio,
    'academic_profile': academic.toJson(),
    'study_profile': study.toJson(),
    'group_role_profile': groupDynamic.toJson(),
  };

  factory User.fromJson(Map<String, dynamic> json) {
    debugPrint(json.toString());
    final firebaseUid = json['firebase_uid'].toString();
    final displayName = json['display_name']?.toString() ?? '';

    assert(firebaseUid.isNotEmpty, 'firebase_uid must not be empty');
    assert(displayName.isNotEmpty, 'User display_name must not be empty');

    return User(
      firebaseUid: firebaseUid,
      displayName: displayName,
      age: json['age'],
      pronouns: json['pronouns']?.toString(),
      bio: json['bio']?.toString(),
      academic: AcademicProfile.fromJson(json['academic_profile']),
      study: StudyProfile.fromJson(json['study_profile']),
      groupDynamic: GroupRoleProfile.fromJson(json['group_role_profile']),
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
    );
  }
}
