import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

import 'package:dcu_groups/services/db/db_group.dart';
import 'package:dcu_groups/services/db/db_chat.dart';
import 'package:dcu_groups/services/db/models/models.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/server/response.dart';

@GenerateNiceMocks([MockSpec<Server>(), MockSpec<AuthService>()])
import 'db_test.mocks.dart';

void main() {
  late MockServer mockServer;
  late MockAuthService mockAuth;
  late GroupDatabaseService groupService;
  late ChatDatabaseService chatService;

  setUp(() {
    mockServer = MockServer();
    mockAuth = MockAuthService();
    groupService = GroupDatabaseService(server: mockServer, auth: mockAuth);
    chatService = ChatDatabaseService(server: mockServer, auth: mockAuth);
    when(mockAuth.getIdToken()).thenAnswer((_) async => 'fake_token');
  });

  tearDown(() {
    reset(mockServer);
    reset(mockAuth);
  });

  group('getCategories', () {
    test('1. returns mapped list on success', () async {
      final json = [
        {'id': 1, 'name': 'Academic'},
      ];
      when(
        mockServer.get<List<dynamic>>(
          '/api/categories/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(json));
      final result = await groupService.getCategories();
      expect(result.length, 1);
      expect(result.first.name, 'Academic');
    });

    test('2. returns empty list on failure', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.error(statusCode: 404));
      final result = await groupService.getCategories();
      expect(result, isEmpty);
    });
  });

  group('getCategory', () {
    test('1. returns model on success', () async {
      when(
        mockServer.get<Map<String, dynamic>>(
          '/api/categories/1/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success({'id': 1, 'name': 'Sports'}),
      );
      final result = await groupService.getCategory(1);
      expect(result?.name, 'Sports');
    });
  });

  group('getGroups', () {
    test('1. constructs complex query parameters correctly', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.getGroups(
        userGroupsOnly: true,
        type: GroupType.clubSociety,
        categoryIds: [10, 11],
      );
      verify(
        mockServer.get(
          argThat(
            allOf(
              contains('user_groups=true'),
              contains('type=club_society'),
              contains('category=10'),
              contains('category=11'),
            ),
          ),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });

  group('Specific Path Getters', () {
    test('1. getOwnedGroups calls correct endpoint', () async {
      when(
        mockServer.get<List<dynamic>>(
          '/api/users/me/groups/owned/',
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.getOwnedGroups();
      verify(
        mockServer.get(
          '/api/users/me/groups/owned/',
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).called(1);
    });
  });

  group('createGroup', () {
    test('1. sends full body and returns model', () async {
      final mockJson = {'id': 1, 'name': 'Group A', 'member_limit': 5};
      when(
        mockServer.post<Map<String, dynamic>>(
          '/api/groups/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(mockJson));
      final result = await groupService.createGroup(
        name: 'Group A',
        type: GroupType.regular,
        categories: [Category(id: 1, name: 'C1')],
        memberLimit: 5,
        moodleGroupingId: 123,
      );
      expect(result?.id, 1);
      verify(
        mockServer.post(
          any,
          argThat(containsPair('moodle_grouping_id', 123)),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });

  group('updateGroup', () {
    test('1. sends patch body and returns model', () async {
      when(
        mockServer.patch<Map<String, dynamic>>(
          '/api/groups/1/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success({'id': 1, 'name': 'New Name'}),
      );
      final result = await groupService.updateGroup(
        groupId: 1,
        name: 'New Name',
      );
      expect(result?.name, 'New Name');
      verify(
        mockServer.patch(
          any,
          {'name': 'New Name'},
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });

  group('Boolean Actions', () {
    test('1. deleteGroup returns true on ok', () async {
      when(
        mockServer.delete<dynamic>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.ok());
      expect(await groupService.deleteGroup(1), isTrue);
    });
  });

  group('Member Management', () {
    test('1. addMemberToGroup posts user_id', () async {
      when(
        mockServer.post<dynamic>(
          any,
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.ok());
      final res = await groupService.addMemberToGroup(groupId: 1, userId: 'u1');
      expect(res, isTrue);
      verify(
        mockServer.post(
          argThat(contains('add_member')),
          {'user_id': 'u1'},
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('2. removeMemberFromGroup posts user_id', () async {
      when(
        mockServer.post<dynamic>(
          any,
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.ok());
      final res = await groupService.removeMemberFromGroup(
        groupId: 1,
        userId: 'u1',
      );
      expect(res, isTrue);
      verify(
        mockServer.post(
          argThat(contains('remove_member')),
          {'user_id': 'u1'},
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('3. transferLeadership posts new leader id', () async {
      when(
        mockServer.post<dynamic>(
          any,
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.ok());
      final res = await groupService.transferLeadership(
        groupId: 1,
        newLeaderId: 'u2',
      );
      expect(res, isTrue);
      verify(
        mockServer.post(
          argThat(contains('transfer_leadership')),
          {'user_id': 'u2'},
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });

<<<<<<< HEAD
=======
  group('discoverGroups', () {
    test('1. returns mapped list on success', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([
        {'id': 1, 'name': 'Study Group', 'type': 'academic', 'member_limit': 10},
      ]));
      final result = await groupService.discoverGroups();
      expect(result.length, 1);
      expect(result.first.name, 'Study Group');
      expect(result.first.type, GroupType.academic);
    });

    test('2. returns empty list on failure', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.error(statusCode: 500));
      final result = await groupService.discoverGroups();
      expect(result, isEmpty);
    });

    test('3. returns empty list on exception', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenThrow(Exception('Network error'));
      final result = await groupService.discoverGroups();
      expect(result, isEmpty);
    });

    test('4. passes search query param', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups(search: 'flutter');
      verify(
        mockServer.get(
          argThat(contains('search=flutter')),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('5. passes categories as comma-separated query param', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups(categoryIds: [3, 7]);
      verify(
        mockServer.get(
          argThat(contains('categories=3%2C7')),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('6. passes group type query param', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups(groupType: GroupType.clubSociety);
      verify(
        mockServer.get(
          argThat(contains('type=club_society')),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('7. calls /api/groups/discover/ endpoint', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups();
      verify(
        mockServer.get(
          argThat(contains('/api/groups/discover/')),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('8. no query params when no filters provided', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups();
      verify(
        mockServer.get(
          argThat(isNot(contains('?'))),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('9. combines search, categories, and type params', () async {
      when(
        mockServer.get<List<dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success([]));
      await groupService.discoverGroups(
        search: 'maths',
        categoryIds: [2],
        groupType: GroupType.academic,
      );
      verify(
        mockServer.get(
          argThat(allOf(
            contains('search=maths'),
            contains('categories=2'),
            contains('type=academic'),
          )),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });

>>>>>>> e32441277066619e15fd160499c3c8f389b56f3e
  group('Chat & Messaging', () {
    test('1. getGroupChat returns model', () async {
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success({'id': 1, 'group': 10}));
      final chat = await chatService.getGroupChat(10);
      expect(chat?.groupId, 10);
    });

    test('2. sendMessage posts content', () async {
      when(
        mockServer.post<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success({
          'id': 9,
          'content': 'test',
          'chat': 1,
          'sender': 1,
        }),
      );
      final msg = await chatService.sendMessageToChat(chatId: 1, content: 'test');
      expect(msg?.content, 'test');
      verify(
        mockServer.post(
          any,
          argThat(containsPair('content', 'test')),
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
  });
}
