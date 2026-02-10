import 'dart:developer' as dev;
import 'dart:js_interop';

enum GroupRole { owner, member, admin }

extension GroupRoleExtension on GroupRole {
  String get displayString {
    switch (this) {
      case GroupRole.owner:
        return 'Leader';
      case GroupRole.admin:
        return 'Administrator';
      case GroupRole.member:
        return 'Member';
    }
  }

  static GroupRole fromString(String? role) {
    switch (role) {
      case 'Leader':
        return GroupRole.owner;
      case 'Administrator':
        return GroupRole.admin;
      case 'Member':
      default:
        return GroupRole.member;
    }
  }
}

enum GroupType {
  academic,
  clubSociety,
  regular;

  String toJson() {
    switch (this) {
      case GroupType.academic:
        return 'academic';
      case GroupType.clubSociety:
        return 'club_society';
      case GroupType.regular:
        return 'regular';
    }
  }

  static GroupType fromJson(String value) {
    switch (value) {
      case 'academic':
        return GroupType.academic;
      case 'club_society':
        return GroupType.clubSociety;
      case 'regular':
        return GroupType.regular;
      default:
        return GroupType.regular;
    }
  }

  String get displayName {
    switch (this) {
      case GroupType.academic:
        return 'Academic';
      case GroupType.clubSociety:
        return 'Club & Society';
      case GroupType.regular:
        return 'Regular';
    }
  }
}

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
    dev.log('Category toJson: $data', name: 'GroupModel');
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
    dev.log('Category fromJson: $json => $category', name: 'GroupModel');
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

class Group {
  final int? id;
  final String name;
  final GroupType type;
  final List<Category> categories;
  final int memberLimit;
  final int? moodleGroupingId;
  final int? moodleId;
  final int? leaderId;
  final DateTime createdAt;
  final List<Membership> members;
  final int memberCount;

  Group({
    this.id,
    required this.name,
    this.type = GroupType.regular,
    this.categories = const [],
    this.memberLimit = 50,
    this.moodleGroupingId,
    this.moodleId,
    this.leaderId,
    DateTime? createdAt,
    this.members = const [],
    int? memberCount,
  }) : createdAt = createdAt ?? DateTime.now(),
       memberCount = memberCount ?? members.length;

  bool get isFull => memberCount >= memberLimit;

  int get availableSlots => memberLimit - memberCount;

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
      'type': type.toJson(),
      'category_ids': categories.map((c) => c.id).toList(),
      'member_limit': memberLimit,
      'moodle_grouping_id': moodleGroupingId,
      'moodle_id': moodleId,
      'leader': leaderId,
      'created_at': createdAt.toIso8601String(),
      'members': members.map((m) => m.toJson()).toList(),
    };
    dev.log('Group toJson: $data', name: 'GroupModel');
    return data;
  }

  factory Group.fromJson(Map<String, dynamic> json) {
    final group = Group(
      id: json['id'] as int?,
      name: json['name']?.toString() ?? '',
      type: json['type'] != null
          ? GroupType.fromJson(json['type'].toString())
          : GroupType.regular,
      categories:
          (json['categories'] as List<dynamic>?)
              ?.map((c) => Category.fromJson(c))
              .toList() ??
          [],
      memberLimit: json['member_limit'] as int? ?? 50,
      moodleGroupingId: json['moodle_grouping_id'],
      moodleId: json['moodle_id'] as int?,
      leaderId: json['leader'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      members:
          (json['members'] as List<dynamic>?)
              ?.map((m) => Membership.fromJson(m))
              .toList() ??
          [],
      memberCount: json['member_count'] as int?,
    );
    dev.log(
      'Group fromJson: $json => ${group.toJson().toString()}',
      name: 'GroupModel',
    );
    return group;
  }
  factory Group.fromMoodleJson(Map<String, dynamic> json) {
    if (json['members'] == null) throw Exception("members must not be null");
    final group = Group(
      name: json['name']?.toString() ?? '',
      type: GroupType.academic,
      categories: [],
      memberLimit: json['member_limit'] as int? ?? 50,
      moodleGroupingId: json['moodle_grouping_id'],
      moodleId: json['id'] as int?,
      leaderId: json['leader'] as int?,
      createdAt: DateTime.now(),
      members: // need to ensure specific req format need to fetch from server if possible
          (json['members'] as List<dynamic>?)
              ?.map((m) => Membership.fromJson(m))
              .toList() ??
          [],
      memberCount: json['member_count'] as int?,
    );
    dev.log(
      'Group fromMoodleJson: $json => ${group.toJson().toString()}',
      name: 'GroupModel',
    );
    return group;
  }

  Group copyWith({
    int? id,
    String? name,
    GroupType? type,
    List<Category>? categories,
    int? memberLimit,
    int? moodleGroupingId,
    int? moodleId,
    int? leaderId,
    DateTime? createdAt,
    List<Membership>? members,
    int? memberCount,
  }) {
    return Group(
      id: id ?? this.id,
      name: name ?? this.name,
      type: type ?? this.type,
      categories: categories ?? this.categories,
      memberLimit: memberLimit ?? this.memberLimit,
      moodleGroupingId: moodleGroupingId ?? this.moodleGroupingId,
      moodleId: moodleId ?? this.moodleId,
      leaderId: leaderId ?? this.leaderId,
      createdAt: createdAt ?? this.createdAt,
      members: members ?? this.members,
      memberCount: memberCount ?? this.memberCount,
    );
  }
}

class Membership {
  final int? id;
  final String userId;
  final String userDisplayName;
  final String role;
  final DateTime joinedAt;

  Membership({
    this.id,
    required this.userId,
    this.userDisplayName = '',
    required this.role,
    DateTime? joinedAt,
  }) : joinedAt = joinedAt ?? DateTime.now();

  bool get isLeader => role == GroupRole.owner.displayString;

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'user_id': userId,
      'role': role,
      'joined_at': joinedAt.toIso8601String(),
    };
    dev.log('Membership toJson: $data', name: 'GroupModel');
    return data;
  }

  factory Membership.fromJson(Map<String, dynamic> json) {
    final membership = Membership(
      id: json['id'] as int?,
      userId: json['user_id']?.toString() ?? '',
      userDisplayName:
          json['user_display_name']?.toString() ??
          json['display_name']?.toString() ??
          '',
      role: json['role']?.toString() ?? GroupRole.member.displayString,
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'])
          : null,
    );
    dev.log('Membership fromJson: $json => $membership', name: 'GroupModel');
    return membership;
  }
  // factory Membership.fromMoodleUserJson(Map<String, dynamic> json) {
  //   final membership = Membership(
  //     id: json['id'] as int?,
  //     userId: json['user_id']?.toString() ?? '',
  //     userDisplayName:
  //         json['user_display_name']?.toString() ??
  //         json['display_name']?.toString() ??
  //         '',
  //     role: json['role']?.toString() ?? GroupRole.member.displayString,
  //     joinedAt: json['joined_at'] != null
  //         ? DateTime.parse(json['joined_at'])
  //         : null,
  //   );
  //   dev.log('Membership fromJson: $json => $membership', name: 'GroupModel');
  //   return membership;
  // }
}

class GroupChat {
  final int? id;
  final int groupId;
  final String groupName;
  final DateTime createdAt;
  final List<Message> messages;

  GroupChat({
    this.id,
    required this.groupId,
    this.groupName = '',
    DateTime? createdAt,
    this.messages = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'group': groupId,
      'created_at': createdAt.toIso8601String(),
      'messages': messages.map((m) => m.toJson()).toList(),
    };
    dev.log('GroupChat toJson: $data', name: 'GroupModel');
    return data;
  }

  factory GroupChat.fromJson(Map<String, dynamic> json) {
    final chat = GroupChat(
      id: json['id'] as int?,
      groupId: json['group'] as int? ?? 0,
      groupName: json['group_name']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
      messages:
          (json['messages'] as List<dynamic>?)
              ?.map((m) => Message.fromJson(m))
              .toList() ??
          [],
    );
    dev.log('GroupChat fromJson: $json => $chat', name: 'GroupModel');
    return chat;
  }
}

class Message {
  final int? id;
  final int chatId;
  final int senderId;
  final String senderName;
  final String content;
  final DateTime createdAt;

  Message({
    this.id,
    required this.chatId,
    required this.senderId,
    this.senderName = '',
    required this.content,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'chat': chatId,
      'sender': senderId,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
    dev.log('Message toJson: $data', name: 'GroupModel');
    return data;
  }

  factory Message.fromJson(Map<String, dynamic> json) {
    final msg = Message(
      id: json['id'] as int?,
      chatId: json['chat'] as int? ?? 0,
      senderId: json['sender'] as int? ?? 0,
      senderName: json['sender_name']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
    dev.log('Message fromJson: $json => $msg', name: 'GroupModel');
    return msg;
  }
}
