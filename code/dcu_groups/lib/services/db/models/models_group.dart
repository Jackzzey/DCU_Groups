import 'dart:developer' as dev;
import 'models_user.dart';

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

  static GroupRole? fromString(String? role) {
    switch (role) {
      case 'Leader':
        return GroupRole.owner;
      case 'Administrator':
        return GroupRole.admin;
      case 'Member':
        return GroupRole.member;
      default:
        return null;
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

class Group {
  final int? id;
  final String name;
  final GroupType type;
  final List<Category> categories;
  final int memberLimit;
  final int? moodleGroupingId;
  final int? moodleId;
  final String? leaderId;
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
  })  : createdAt = createdAt ?? DateTime.now(),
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
      'member_count': memberCount,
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
      categories: (json['categories'] as List<dynamic>?)
              ?.map((c) => Category.fromJson(c))
              .toList() ??
          [],
      memberLimit: json['member_limit'] as int? ?? 50,
      moodleGroupingId: json['moodle_grouping_id'] as int?,
      moodleId: json['moodle_id'] as int?,
      leaderId: json['leader']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      members: (json['members'] as List<dynamic>?)
              ?.map((m) => Membership.fromJson(m))
              .toList() ??
          [],
      memberCount: json['member_count'] as int?,
    );
    dev.log(
      'Group fromJson: ${group.name} (${group.memberCount} members)',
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
    String? leaderId,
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
      'user_display_name': userDisplayName,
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
      userDisplayName: json['user_display_name']?.toString() ??
          json['display_name']?.toString() ??
          '',
      role: json['role']?.toString() ?? GroupRole.member.displayString,
      joinedAt: json['joined_at'] != null
          ? DateTime.parse(json['joined_at'])
          : DateTime.now(),
    );
    dev.log('Membership fromJson: ${membership.userDisplayName} (${membership.role})',
        name: 'GroupModel');
    return membership;
  }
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
      'group_name': groupName,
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
          : DateTime.now(),
      messages: (json['messages'] as List<dynamic>?)
              ?.map((m) => Message.fromJson(m))
              .toList() ??
          [],
    );
    dev.log('GroupChat fromJson: ${chat.groupName}', name: 'GroupModel');
    return chat;
  }
}

class Message {
  final int? id;
  final int chatId;
  final String senderId;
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
      'sender_name': senderName,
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
      senderId: json['sender']?.toString() ?? '',
      senderName: json['sender_name']?.toString() ?? '',
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
    );
    dev.log('Message fromJson: ${msg.senderName}: ${msg.content}',
        name: 'GroupModel');
    return msg;
  }
}

class CalendarEvent {
  final int? id;
  final int groupId;
  final String title;
  final String description;
  final DateTime startTime;
  final DateTime endTime;
  final String? createdById;
  final String? createdByName;
  final DateTime createdAt;
  final DateTime updatedAt;

  CalendarEvent({
    this.id,
    required this.groupId,
    required this.title,
    this.description = '',
    required this.startTime,
    required this.endTime,
    this.createdById,
    this.createdByName,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'group': groupId,
      'title': title,
      'description': description,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'created_by': createdById,
      'created_by_name': createdByName,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory CalendarEvent.fromJson(Map<String, dynamic> json) {
    return CalendarEvent(
      id: json['id'] as int?,
      groupId: json['group'] as int? ?? 0,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      startTime: json['start_time'] != null
          ? DateTime.parse(json['start_time'])
          : DateTime.now(),
      endTime: json['end_time'] != null
          ? DateTime.parse(json['end_time'])
          : DateTime.now().add(const Duration(hours: 1)),
      createdById: json['created_by_id']?.toString(),
      createdByName: json['created_by_name']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }

  CalendarEvent copyWith({
    int? id,
    int? groupId,
    String? title,
    String? description,
    DateTime? startTime,
    DateTime? endTime,
    String? createdById,
    String? createdByName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return CalendarEvent(
      id: id ?? this.id,
      groupId: groupId ?? this.groupId,
      title: title ?? this.title,
      description: description ?? this.description,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      createdById: createdById ?? this.createdById,
      createdByName: createdByName ?? this.createdByName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
enum RequestStatus {
  pending,
  approved,
  rejected;

  String toJson() {
    return name;
  }

  static RequestStatus fromJson(String value) {
    return RequestStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => RequestStatus.pending,
    );
  }
}

class GroupJoinRequest {
  final int? id;
  final String userId;
  final String userName;
  final int groupId;
  final String groupName;
  final RequestStatus status;
  final String message;
  final DateTime createdAt;
  final DateTime updatedAt;

  GroupJoinRequest({
    this.id,
    required this.userId,
    this.userName = '',
    required this.groupId,
    this.groupName = '',
    this.status = RequestStatus.pending,
    this.message = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user': userId,
      'user_name': userName,
      'group': groupId,
      'group_name': groupName,
      'status': status.toJson(),
      'message': message,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory GroupJoinRequest.fromJson(Map<String, dynamic> json) {
    return GroupJoinRequest(
      id: json['id'] as int?,
      userId: json['user_id']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? '',
      groupId: json['group'] as int? ?? 0,
      groupName: json['group_name']?.toString() ?? '',
      status: RequestStatus.fromJson(json['status']?.toString() ?? 'pending'),
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }
}

class GroupInvitation {
  final int? id;
  final String fromUserId;
  final String fromUserName;
  final String toUserId;
  final String toUserName;
  final int groupId;
  final String groupName;
  final RequestStatus status;
  final String message;
  final DateTime createdAt;
  final DateTime updatedAt;

  GroupInvitation({
    this.id,
    required this.fromUserId,
    this.fromUserName = '',
    required this.toUserId,
    this.toUserName = '',
    required this.groupId,
    this.groupName = '',
    this.status = RequestStatus.pending,
    this.message = '',
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'from_user': fromUserId,
      'from_user_name': fromUserName,
      'to_user': toUserId,
      'to_user_name': toUserName,
      'group': groupId,
      'group_name': groupName,
      'status': status.toJson(),
      'message': message,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory GroupInvitation.fromJson(Map<String, dynamic> json) {
    return GroupInvitation(
      id: json['id'] as int?,
      fromUserId: json['from_user_id']?.toString() ?? '',
      fromUserName: json['from_user_name']?.toString() ?? '',
      toUserId: json['to_user_id']?.toString() ?? '',
      toUserName: json['to_user_name']?.toString() ?? '',
      groupId: json['group'] as int? ?? 0,
      groupName: json['group_name']?.toString() ?? '',
      status: RequestStatus.fromJson(json['status']?.toString() ?? 'pending'),
      message: json['message']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : DateTime.now(),
      updatedAt: json['updated_at'] != null
          ? DateTime.parse(json['updated_at'])
          : DateTime.now(),
    );
  }
}
