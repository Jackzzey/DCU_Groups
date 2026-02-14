Map<String, dynamic> mockUserJson(String uid) => <String, dynamic>{
  'firebase_uid': uid,
  'display_name': 'Test User',
  'academic_profile': <String, dynamic>{
    'degree': 'Computer Science',
    'year': 1,
    'courses': [],
  },
  'study_profile': <String, dynamic>{
    'style': 'mixed',
    'availability': {
      'days': ['mon'],
      'time_range': {'start_time': 9, 'end_time': 17},
    },
  },
  'group_role_profile': <String, dynamic>{},
};
