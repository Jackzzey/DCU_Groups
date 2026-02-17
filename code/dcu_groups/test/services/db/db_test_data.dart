import 'dart:math';

String randomStr(int len) {
  const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
  return List.generate(len, (i) => chars[Random().nextInt(chars.length)]).join();
}

int randomId() => Random().nextInt(10000);

Map<String, dynamic> createMockCategoryJson({int? id, String? name}) {
  return {
    'id': id ?? randomId(),
    'name': name ?? 'Category-${randomStr(4)}',
  };
}

Map<String, dynamic> createMockGroupJson({int? id, String? name}) {
  return {
    'id': id ?? randomId(),
    'name': name ?? 'Group-${randomStr(5)}',
    'type': 'regular',
    'member_limit': 5,
    'categories': [createMockCategoryJson()],
  };
}

Map<String, dynamic> createMockMembershipJson({
  int? id,
  String? userId,
  String? displayName,
  String? role,
}) {
  return {
    'id': id ?? randomId(),
    'user_id': userId ?? 'user-${randomStr(6)}',
    'user_display_name': displayName ?? 'User ${randomStr(4)}',
    'role': role ?? 'Member',
  };
}

Map<String, dynamic> createMockMessageJson({
  int? id,
  int? chatId,
  String? senderId,
  String? content,
}) {
  return {
    'id': id ?? randomId(),
    'chat': chatId ?? randomId(),
    'sender': senderId ?? 'sender-${randomStr(6)}',
    'sender_name': 'Sender ${randomStr(4)}',
    'content': content ?? 'Message ${randomStr(8)}',
    'created_at': DateTime.now().toIso8601String(),
  };
}

Map<String, dynamic> createMockGroupChatJson({int? id, int? groupId}) {
  return {
    'id': id ?? randomId(),
    'group': groupId ?? randomId(),
    'group_name': 'Chat Group ${randomStr(4)}',
    'messages': [createMockMessageJson()],
  };
}

Map<String, dynamic> createMockUserJson({String? uid, String? name}) {
  return {
    'firebase_uid': uid ?? 'uid-${randomStr(8)}',
    'display_name': name ?? 'User ${randomStr(4)}',
    'age': 21,
    'bio': 'Test bio',
    'pronouns': 'They/Them',
    'moodle_id': randomId(),
    'degree': 'Computer Science',
    'year': 2,
    'interests': [createMockCategoryJson()],
    'friends': [],
    'study_profile': {
      'style': 'mixed',
      'focus': 0.5,
      'collaboration': 0.6,
      'urgency': 0.4,
      'availability': {
        'days': ['mon', 'wed'],
        'time_range': {'start_time': 9, 'end_time': 17},
      },
    },
    'group_role_profile': {
      'leadership': 0.7,
      'collaboration': 0.8,
      'creativity': 0.5,
      'reliability': 0.9,
    },
  };
}

Map<String, dynamic> createMockCalendarEventJson({
  int? id,
  int? groupId,
  String? title,
}) {
  return {
    'id': id ?? randomId(),
    'group': groupId ?? randomId(),
    'title': title ?? 'Event ${randomStr(4)}',
    'description': 'Description ${randomStr(8)}',
    'start_time': DateTime.now().toIso8601String(),
    'end_time': DateTime.now().add(const Duration(hours: 1)).toIso8601String(),
    'created_by_id': 'user-${randomStr(6)}',
    'created_by_name': 'Creator ${randomStr(4)}',
    'created_at': DateTime.now().toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

Map<String, dynamic> createMockGroupingSettingsJson() {
  return {
    'id': randomId(),
    'max_group_size': 5,
    'min_group_size': 2,
    'auto_group_after_enrollment': true,
    'late_joiner_policy': 'fill_gaps',
    'professional_networking': false,
    'heterogeneous_grouping': false,
    'allow_recollaboration': true,
    'manual_constraints': <String, dynamic>{},
  };
}

Map<String, dynamic> createMockGroupingJson({int? assignmentId}) {
  return {
    'id': randomId(),
    'assignment_id': assignmentId ?? randomId(),
    'group_count': 5,
    'settings': createMockGroupingSettingsJson(),
    'created_at': DateTime.now().toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

Map<String, dynamic> createMockCourseJson({int? id, String? fullname}) {
  return {
    'id': id ?? randomId(),
    'code': 'CS${randomId() % 1000}',
    'name': 'Course ${randomStr(4)}',
    'fullname': fullname ?? 'Full Course Name ${randomStr(6)}',
    'summary': 'A course summary.',
    'semester': 'S1',
  };
}

Map<String, dynamic> createMockAssignmentJson({int? id, String? name}) {
  return {
    'id': id ?? randomId(),
    'name': name ?? 'Assignment ${randomStr(4)}',
    'course': randomId(),
    'courseName': 'Course Name',
    'duedate': DateTime.now().millisecondsSinceEpoch ~/ 1000,
    'teamsubmission': 1,
  };
}

Map<String, dynamic> createMockGroupJoinRequestJson({
  int? id,
  int? groupId,
  String? userId,
}) {
  return {
    'id': id ?? randomId(),
    'user_id': userId ?? 'user-${randomStr(6)}',
    'user_name': 'User ${randomStr(4)}',
    'group': groupId ?? randomId(),
    'group_name': 'Group ${randomStr(4)}',
    'status': 'pending',
    'message': 'Let me in!',
    'created_at': DateTime.now().toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}

Map<String, dynamic> createMockGroupInvitationJson({
  int? id,
  int? groupId,
}) {
  return {
    'id': id ?? randomId(),
    'from_user_id': 'from-${randomStr(6)}',
    'from_user_name': 'From User ${randomStr(4)}',
    'to_user_id': 'to-${randomStr(6)}',
    'to_user_name': 'To User ${randomStr(4)}',
    'group': groupId ?? randomId(),
    'group_name': 'Group ${randomStr(4)}',
    'status': 'pending',
    'message': 'Join us!',
    'created_at': DateTime.now().toIso8601String(),
    'updated_at': DateTime.now().toIso8601String(),
  };
}
