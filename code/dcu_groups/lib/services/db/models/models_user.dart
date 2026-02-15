import 'dart:developer' as dev;

enum StudyStyle { solo, group, mixed }

enum Weekday { mon, tue, wed, thu, fri, sat, sun }

class Category {
  final int id;
  final String name;
  final String description;
  final DateTime createdAt;

  Category({
    required this.id,
    required this.name,
    this.description = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
      'description': description,
      'created_at': createdAt.toIso8601String(),
    };
    dev.log('Category toJson: $data', name: 'UserModel');
    return data;
  }

  factory Category.fromJson(Map<String, dynamic> json) {
    final category = Category(
      id: json['id'] as int,
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
    dev.log('Category fromJson: $json => $category', name: 'UserModel');
    return category;
  }

  @override
  String toString() => name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Category && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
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
    dev.log('TimeRange toJson: $data', name: 'UserModel');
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
    dev.log('TimeRange fromJson: $json => $range', name: 'UserModel');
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
    dev.log('Availability toJson: $data', name: 'UserModel');
    return data;
  }

  factory Availability.fromJson(Map<String, dynamic> json) {
    final availability = Availability(
      days: (json['days'] as List<dynamic>?)
              ?.map((d) {
                if (d is String) {
                  return Weekday.values.firstWhere(
                    (e) => e.name == d,
                    orElse: () => Weekday.mon,
                  );
                }
                return Weekday.mon;
              })
              .toList() ??
          [],
      timeRange: TimeRange.fromJson(json['time_range'] ?? {}),
    );
    dev.log('Availability fromJson: $json => $availability', name: 'UserModel');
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
    dev.log('StudyProfile toJson: $data', name: 'UserModel');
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
    dev.log('StudyProfile fromJson: $json => $profile', name: 'UserModel');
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
    dev.log('GroupRoleProfile toJson: $data', name: 'UserModel');
    return data;
  }

  factory GroupRoleProfile.fromJson(Map<String, dynamic> json) {
    final profile = GroupRoleProfile(
      leadership: (json['leadership'] as num?)?.toDouble() ?? 0.0,
      collaboration: (json['collaboration'] as num?)?.toDouble() ?? 0.0,
      creativity: (json['creativity'] as num?)?.toDouble() ?? 0.0,
      reliability: (json['reliability'] as num?)?.toDouble() ?? 0.0,
    );
    dev.log('GroupRoleProfile fromJson: $json => $profile', name: 'UserModel');
    return profile;
  }
}

class Friend {
  final String firebaseUid;
  final String displayName;
  final String? bio;
  final String? pronouns;

  Friend({
    required this.firebaseUid,
    required this.displayName,
    this.bio,
    this.pronouns,
  });

  factory Friend.fromJson(Map<String, dynamic> json) {
    return Friend(
      firebaseUid: json['firebase_uid']?.toString() ?? '',
      displayName: json['display_name']?.toString() ?? '',
      bio: json['bio']?.toString(),
      pronouns: json['pronouns']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'firebase_uid': firebaseUid,
      'display_name': displayName,
      'bio': bio,
      'pronouns': pronouns,
    };
  }
}

class FriendRequest {
  final int id;
  final String fromUser;
  final String toUser;
  final String? fromUserDisplayName;
  final String? toUserDisplayName;
  final String status;
  final DateTime createdAt;
  final DateTime updatedAt;

  FriendRequest({
    required this.id,
    required this.fromUser,
    required this.toUser,
    this.fromUserDisplayName,
    this.toUserDisplayName,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';

  factory FriendRequest.fromJson(Map<String, dynamic> json) {
    return FriendRequest(
      id: json['id'] as int,
      fromUser: json['from_user']?.toString() ?? '',
      toUser: json['to_user']?.toString() ?? '',
      fromUserDisplayName: json['from_user_display_name']?.toString(),
      toUserDisplayName: json['to_user_display_name']?.toString(),
      status: json['status']?.toString() ?? 'pending',
      createdAt: DateTime.parse(json['created_at']),
      updatedAt: DateTime.parse(json['updated_at']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_user': fromUser,
      'to_user': toUser,
      'from_user_display_name': fromUserDisplayName,
      'to_user_display_name': toUserDisplayName,
      'status': status,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }
}

class UserModel {
  String firebaseUid;
  String displayName;
  int? age;
  String? bio;
  String? pronouns;
  int? moodleId;
  String? degree;
  int? year;
  List<Category> interests;
  List<Friend> friends;
  StudyProfile? study;
  GroupRoleProfile? groupDynamic;
  DateTime createdAt;

  UserModel({
    required this.firebaseUid,
    required this.displayName,
    this.age,
    this.bio,
    this.pronouns,
    this.moodleId,
    this.degree,
    this.year,
    this.interests = const [],
    this.friends = const [],
    this.study,
    this.groupDynamic,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'firebase_uid': firebaseUid,
      'display_name': displayName,
      'age': age,
      'pronouns': pronouns,
      'bio': bio,
      'moodle_id': moodleId,
      'degree': degree,
      'year': year,
      'interests': interests.map((i) => i.toJson()).toList(),
      'friends': friends.map((f) => f.toJson()).toList(),
      if (study != null) 'study_profile': study!.toJson(),
      if (groupDynamic != null) 'group_role_profile': groupDynamic!.toJson(),
    };
    dev.log('User toJson: $data', name: 'UserModel');
    return data;
  }

  UserModel copyWith({
    String? firebaseUid,
    String? displayName,
    int? age,
    String? bio,
    String? pronouns,
    Object? moodleId = _sentinel,
    String? degree,
    Object? year = _sentinel,
    List<Category>? interests,
    List<Friend>? friends,
    StudyProfile? study,
    GroupRoleProfile? groupDynamic,
    DateTime? createdAt,
  }) {
    return UserModel(
      firebaseUid: firebaseUid ?? this.firebaseUid,
      displayName: displayName ?? this.displayName,
      age: age ?? this.age,
      bio: bio ?? this.bio,
      pronouns: pronouns ?? this.pronouns,
      moodleId: moodleId == _sentinel ? this.moodleId : moodleId as int?,
      degree: degree ?? this.degree,
      year: year == _sentinel ? this.year : year as int?,
      interests: interests ?? this.interests,
      friends: friends ?? this.friends,
      study: study ?? this.study,
      groupDynamic: groupDynamic ?? this.groupDynamic,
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
      moodleId: json['moodle_id'] as int?,
      degree: json['degree']?.toString(),
      year: json['year'] as int?,
      interests: (json['interests'] as List<dynamic>?)
              ?.map((i) => Category.fromJson(i))
              .toList() ??
          [],
      friends: (json['friends'] as List<dynamic>?)
              ?.map((f) => Friend.fromJson(f))
              .toList() ??
          [],
      study: json['study_profile'] != null
          ? StudyProfile.fromJson(json['study_profile'])
          : null,
      groupDynamic: json['group_role_profile'] != null
          ? GroupRoleProfile.fromJson(json['group_role_profile'])
          : null,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
    dev.log('User fromJson: $json => $user', name: 'UserModel');
    return user;
  }

  static const _sentinel = Object();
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