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
    'type': 'project',
    'member_limit': 5,
    'categories': [createMockCategoryJson()],
  };
}