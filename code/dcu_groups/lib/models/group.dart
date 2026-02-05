import 'dart:developer' as dev;

enum GroupRole { owner, member, admin }

class Group {
  final int? id;
  final String name;
  final int? moodleGroupingId;
  final int? moodleId;
  final int? leaderId;
  final DateTime createdAt;
  final List<Membership> members;

  Group({
    this.id,
    required this.name,
    this.moodleGroupingId,
    this.moodleId,
    this.leaderId,
    DateTime? createdAt,
    this.members = const [],
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toJson() {
    final data = {
      'id': id,
      'name': name,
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
    );
    dev.log('Group fromJson: $json => $group', name: 'GroupModel');
    return group;
  }
}

class Membership {
  final int? id;
  final String userId;
  final String role;

  static const String ROLE_LEADER = 'leader';
  static const String ROLE_MEMBER = 'member';

  Membership({this.id, required this.userId, required this.role});

  Map<String, dynamic> toJson() {
    final data = {'id': id, 'user_id': userId, 'role': role};
    dev.log('Membership toJson: $data', name: 'GroupModel');
    return data;
  }

  factory Membership.fromJson(Map<String, dynamic> json) {
    final membership = Membership(
      id: json['id'] as int?,
      userId: json['user_id']?.toString() ?? '',
      role: json['role']?.toString() ?? ROLE_MEMBER,
    );
    dev.log('Membership fromJson: $json => $membership', name: 'GroupModel');
    return membership;
  }
}

class GroupChat {
  final int? id;
  final int groupId;
  final DateTime createdAt;
  final List<Message> messages;

  GroupChat({
    this.id,
    required this.groupId,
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
  final String content;
  final DateTime createdAt;

  Message({
    this.id,
    required this.chatId,
    required this.senderId,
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
      content: json['content']?.toString() ?? '',
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'])
          : null,
    );
    dev.log('Message fromJson: $json => $msg', name: 'GroupModel');
    return msg;
  }
}
