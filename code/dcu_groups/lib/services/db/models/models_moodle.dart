import 'dart:developer' as dev;

class Course {
  final int id;
  final String code;
  final String name;
  final String fullname;
  final String? summary;
  final String? courseImage;
  final String semester;

  const Course({
    required this.id,
    required this.code,
    required this.name,
    required this.fullname,
    this.summary,
    this.courseImage,
    this.semester = '',
  });

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'code': code,
      'name': name,
      'fullname': fullname,
      'summary': summary,
      'courseimage': courseImage,
      'semester': semester,
    };
    dev.log('Course toJson: $data', name: 'MoodleModel');
    return data;
  }

  factory Course.fromJson(Map<String, dynamic> json) {
    final course = Course(
      id: json['id'] as int? ?? 0,
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? json['shortname']?.toString() ?? '',
      fullname: json['fullname']?.toString() ?? json['name']?.toString() ?? '',
      summary: json['summary']?.toString(),
      courseImage: json['courseimage']?.toString(),
      semester: json['semester']?.toString() ?? '',
    );
    dev.log('Course fromJson: ${course.fullname}', name: 'MoodleModel');
    return course;
  }

  Course copyWith({
    int? id,
    String? code,
    String? name,
    String? fullname,
    String? summary,
    String? courseImage,
    String? semester,
  }) {
    return Course(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      fullname: fullname ?? this.fullname,
      summary: summary ?? this.summary,
      courseImage: courseImage ?? this.courseImage,
      semester: semester ?? this.semester,
    );
  }

  @override
  String toString() => fullname;
}

class Assignment {
  final int id;
  final String name;
  final int course;
  final String courseName;
  final DateTime? dueDate;
  final bool isGroup;
  final int? teamSubmission;

  const Assignment({
    required this.id,
    required this.name,
    required this.course,
    this.courseName = '',
    this.dueDate,
    this.isGroup = false,
    this.teamSubmission,
  });

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
      'course': course,
      'courseName': courseName,
      'duedate': dueDate != null ? dueDate!.millisecondsSinceEpoch ~/ 1000 : null,
      'teamsubmission': teamSubmission ?? (isGroup ? 1 : 0),
    };
    dev.log('Assignment toJson: $data', name: 'MoodleModel');
    return data;
  }

  factory Assignment.fromJson(Map<String, dynamic> json) {
    DateTime? parseDueDate(dynamic value) {
      if (value == null) return null;
      if (value is int) {
        return DateTime.fromMillisecondsSinceEpoch(value * 1000);
      }
      if (value is String) {
        return DateTime.tryParse(value);
      }
      return null;
    }

    final assignment = Assignment(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      course: json['course'] as int? ?? 0,
      courseName: json['courseName']?.toString() ?? '',
      dueDate: parseDueDate(json['duedate']),
      teamSubmission: json['teamsubmission'] as int?,
      isGroup: (json['teamsubmission'] as int?) == 1,
    );

    dev.log('Assignment fromJson: ${assignment.name}', name: 'MoodleModel');
    return assignment;
  }

  Assignment copyWith({
    int? id,
    String? name,
    int? course,
    String? courseName,
    DateTime? dueDate,
    bool? isGroup,
    int? teamSubmission,
  }) {
    return Assignment(
      id: id ?? this.id,
      name: name ?? this.name,
      course: course ?? this.course,
      courseName: courseName ?? this.courseName,
      dueDate: dueDate ?? this.dueDate,
      isGroup: isGroup ?? this.isGroup,
      teamSubmission: teamSubmission ?? this.teamSubmission,
    );
  }

  @override
  String toString() => name;
}

class MoodleGroup {
  final int id;
  final String name;
  final int? courseId;
  final List<MoodleGroupMember> members;

  const MoodleGroup({
    required this.id,
    required this.name,
    this.courseId,
    this.members = const [],
  });

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
      'courseid': courseId,
      'members': members.map((m) => m.toJson()).toList(),
    };
    dev.log('MoodleGroup toJson: $data', name: 'MoodleModel');
    return data;
  }

  factory MoodleGroup.fromJson(Map<String, dynamic> json) {
    final group = MoodleGroup(
      id: json['id'] as int? ?? 0,
      name: json['name']?.toString() ?? '',
      courseId: json['courseid'] as int?,
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => MoodleGroupMember.fromJson(m))
              .toList() ??
          [],
    );
    dev.log('MoodleGroup fromJson: ${group.name}', name: 'MoodleModel');
    return group;
  }
}

class MoodleGroupMember {
  final List<int> userIds;

  const MoodleGroupMember({this.userIds = const []});

  Map<String, dynamic> toJson() {
    return {'userids': userIds};
  }

  factory MoodleGroupMember.fromJson(Map<String, dynamic> json) {
    return MoodleGroupMember(
      userIds: (json['userids'] as List<dynamic>?)
              ?.map((id) => id as int)
              .toList() ??
          [],
    );
  }
}