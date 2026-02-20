import 'dart:developer' as dev;

enum LateJoinerPolicy {
  fillGaps,
  overflow;

  String toJson() {
    switch (this) {
      case LateJoinerPolicy.fillGaps:
        return 'fill_gaps';
      case LateJoinerPolicy.overflow:
        return 'overflow';
    }
  }

  static LateJoinerPolicy fromJson(String value) {
    switch (value) {
      case 'fill_gaps':
        return LateJoinerPolicy.fillGaps;
      case 'overflow':
        return LateJoinerPolicy.overflow;
      default:
        return LateJoinerPolicy.fillGaps;
    }
  }

  String get displayName {
    switch (this) {
      case LateJoinerPolicy.fillGaps:
        return 'Fill Gaps';
      case LateJoinerPolicy.overflow:
        return 'Overflow';
    }
  }
}

enum GroupingAlgorithm {
  simple('simple'),
  random('random'),
  smart('smart'),
  socialSmart('social_smart');

  final String value;
  const GroupingAlgorithm(this.value);
}

class GroupingSettings {
  final int? id;
  final int maxGroupSize;
  final int minGroupSize;
  final DateTime? enrollmentDeadline;
  final bool autoGroupAfterEnrollment;
  final LateJoinerPolicy lateJoinerPolicy;
  final bool professionalNetworking;
  final bool heterogeneousGrouping;
  final bool allowRecollaboration;
  final Map<String, dynamic> manualConstraints;
  final DateTime createdAt;
  final DateTime updatedAt;

  GroupingSettings({
    this.id,
    this.maxGroupSize = 5,
    this.minGroupSize = 2,
    this.enrollmentDeadline,
    this.autoGroupAfterEnrollment = true,
    this.lateJoinerPolicy = LateJoinerPolicy.fillGaps,
    this.professionalNetworking = false,
    this.heterogeneousGrouping = false,
    this.allowRecollaboration = true,
    this.manualConstraints = const {},
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'max_group_size': maxGroupSize,
      'min_group_size': minGroupSize,
      'enrollment_deadline': enrollmentDeadline?.toIso8601String(),
      'auto_group_after_enrollment': autoGroupAfterEnrollment,
      'late_joiner_policy': lateJoinerPolicy.toJson(),
      'professional_networking': professionalNetworking,
      'heterogeneous_grouping': heterogeneousGrouping,
      'allow_recollaboration': allowRecollaboration,
      'manual_constraints': manualConstraints,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
    dev.log('GroupingSettings toJson: $data', name: 'GroupingModel');
    return data;
  }

  factory GroupingSettings.fromJson(Map<String, dynamic> json) {
    final settings = GroupingSettings(
      id: json['id'] as int?,
      maxGroupSize: json['max_group_size'] as int? ?? 5,
      minGroupSize: json['min_group_size'] as int? ?? 2,
      enrollmentDeadline: json['enrollment_deadline'] != null
          ? DateTime.parse(json['enrollment_deadline'])
          : null,
      autoGroupAfterEnrollment:
          json['auto_group_after_enrollment'] as bool? ?? true,
      lateJoinerPolicy: json['late_joiner_policy'] != null
          ? LateJoinerPolicy.fromJson(json['late_joiner_policy'])
          : LateJoinerPolicy.fillGaps,
      professionalNetworking: json['professional_networking'] as bool? ?? false,
      heterogeneousGrouping: json['heterogeneous_grouping'] as bool? ?? false,
      allowRecollaboration: json['allow_recollaboration'] as bool? ?? true,
      manualConstraints: json['manual_constraints'] as Map<String, dynamic>? ?? {},
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
    dev.log('GroupingSettings fromJson: ${settings.id}', name: 'GroupingModel');
    return settings;
  }

  GroupingSettings copyWith({
    int? id,
    int? maxGroupSize,
    int? minGroupSize,
    DateTime? enrollmentDeadline,
    bool? autoGroupAfterEnrollment,
    LateJoinerPolicy? lateJoinerPolicy,
    bool? professionalNetworking,
    bool? heterogeneousGrouping,
    bool? allowRecollaboration,
    Map<String, dynamic>? manualConstraints,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return GroupingSettings(
      id: id ?? this.id,
      maxGroupSize: maxGroupSize ?? this.maxGroupSize,
      minGroupSize: minGroupSize ?? this.minGroupSize,
      enrollmentDeadline: enrollmentDeadline ?? this.enrollmentDeadline,
      autoGroupAfterEnrollment:
          autoGroupAfterEnrollment ?? this.autoGroupAfterEnrollment,
      lateJoinerPolicy: lateJoinerPolicy ?? this.lateJoinerPolicy,
      professionalNetworking:
          professionalNetworking ?? this.professionalNetworking,
      heterogeneousGrouping:
          heterogeneousGrouping ?? this.heterogeneousGrouping,
      allowRecollaboration: allowRecollaboration ?? this.allowRecollaboration,
      manualConstraints: manualConstraints ?? this.manualConstraints,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class Grouping {
  final int? id;
  final int assignmentId;
  final int? moodleId;
  final int groupCount;
  final GroupingSettings? settings;
  final DateTime createdAt;
  final DateTime updatedAt;

  Grouping({
    this.id,
    required this.assignmentId,
    this.moodleId,
    this.groupCount = 0,
    this.settings,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'assignment_id': assignmentId,
      'moodle_id': moodleId,
      'group_count': groupCount,
      'settings': settings?.toJson(),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
    dev.log('Grouping toJson: $data', name: 'GroupingModel');
    return data;
  }

  factory Grouping.fromJson(Map<String, dynamic> json) {
    final grouping = Grouping(
      id: json['id'] as int?,
      assignmentId: json['assignment_id'] as int? ?? 0,
      moodleId: json['moodle_id'] as int?,
      groupCount: json['group_count'] as int? ?? 0,
      settings: json['settings'] != null
          ? GroupingSettings.fromJson(json['settings'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : null,
    );
    dev.log('Grouping fromJson: assignment ${grouping.assignmentId}',
        name: 'GroupingModel');
    return grouping;
  }

  Grouping copyWith({
    int? id,
    int? assignmentId,
    int? moodleId,
    int? groupCount,
    GroupingSettings? settings,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Grouping(
      id: id ?? this.id,
      assignmentId: assignmentId ?? this.assignmentId,
      moodleId: moodleId ?? this.moodleId,
      groupCount: groupCount ?? this.groupCount,
      settings: settings ?? this.settings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}