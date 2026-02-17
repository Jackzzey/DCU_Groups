Map<String, dynamic> mockUserJson(String uid) => <String, dynamic>{
  'firebase_uid': uid,
  'display_name': 'Test User',
  'moodle_id': 101,
  'degree': 'Computer Science',
  'year': 1,
  'interests': <dynamic>[],
  'friends': <dynamic>[],
  'study_profile': <String, dynamic>{
    'style': 'mixed',
    'focus': 0.5,
    'collaboration': 0.5,
    'urgency': 0.5,
    'availability': {
      'days': ['mon'],
      'time_range': {'start_time': 9, 'end_time': 17},
    },
  },
  'group_role_profile': <String, dynamic>{
    'leadership': 0.7,
    'collaboration': 0.8,
    'creativity': 0.6,
    'reliability': 0.9,
  },
};
