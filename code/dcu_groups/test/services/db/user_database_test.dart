import 'dart:math';

import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/db_user.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([MockSpec<Server>(), MockSpec<AuthService>()])
import 'user_database_test.mocks.dart';

String _rndStr(int len) => String.fromCharCodes(
  Iterable.generate(len, (_) => 97 + Random().nextInt(26)),
);

const String _mockToken = 'fake-token-user-db-xyz';

Map<String, dynamic> _mockUserData() => {
  'firebase_uid': 'test-uid',
  'display_name': 'Test User',
  'email': 'test@dcu.ie',
};

void main() {
  group('UserDatabaseService', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late UserDatabaseService service;

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      service = UserDatabaseService(server: mockServer, auth: mockAuth);
      when(mockAuth.getIdToken()).thenAnswer((_) async => _mockToken);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });

    group('getCurrentUser', () {
      test('1. returns data on success', () async {
        final data = _mockUserData();
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.getCurrentUser();
        expect(result, isNotNull);
        expect(result?['firebase_uid'], equals('test-uid'));
        expect(result?['display_name'], equals('Test User'));
      });

      test('2. returns null when response is error', () async {
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Not found'));

        final result = await service.getCurrentUser();
        expect(result, isNull);
      });

      test('3. returns null on exception', () async {
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Network error'));

        final result = await service.getCurrentUser();
        expect(result, isNull);
      });

      test('4. calls correct URL', () async {
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.getCurrentUser();
        verify(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('5. includes Authorization header', () async {
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.getCurrentUser();
        verify(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: argThat(
              containsPair('Authorization', 'Bearer $_mockToken'),
              named: 'headers',
            ),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('6. returns null when response data is null', () async {
        when(
          mockServer.get<Map<String, dynamic>>(
            '/api/users/me/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(statusCode: 404));

        final result = await service.getCurrentUser();
        expect(result, isNull);
      });
    });

    group('updateCurrentUser', () {
      test('1. returns data on success', () async {
        final data = _mockUserData();
        when(
          mockServer.patch<Map<String, dynamic>>(
            '/api/users/me/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.updateCurrentUser({'display_name': 'New Name'});
        expect(result, isNotNull);
        expect(result?['firebase_uid'], equals('test-uid'));
      });

      test('2. returns null on error', () async {
        when(
          mockServer.patch<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Update failed'));

        final result = await service.updateCurrentUser({'display_name': 'X'});
        expect(result, isNull);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.patch<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.updateCurrentUser({'display_name': 'Check'});
        verify(
          mockServer.patch<Map<String, dynamic>>(
            '/api/users/me/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('4. returns null on exception', () async {
        when(
          mockServer.patch<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Patch error'));

        final result = await service.updateCurrentUser({});
        expect(result, isNull);
      });

      test('5. passes user data as body', () async {
        final updateData = {'display_name': 'Updated', 'bio': 'New Bio'};
        when(
          mockServer.patch<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.updateCurrentUser(updateData);
        verify(
          mockServer.patch<Map<String, dynamic>>(
            any,
            argThat(equals(updateData)),
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('createUser', () {
      test('1. returns data on success', () async {
        final data = _mockUserData();
        when(
          mockServer.post<Map<String, dynamic>>(
            '/api/users/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.createUser({'display_name': 'New User'});
        expect(result, isNotNull);
        expect(result?['firebase_uid'], equals('test-uid'));
      });

      test('2. returns null on error', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Create failed'));

        final result = await service.createUser({});
        expect(result, isNull);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.createUser({'uid': _rndStr(5)});
        verify(
          mockServer.post<Map<String, dynamic>>(
            '/api/users/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('4. returns null on exception', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Post error'));

        final result = await service.createUser({});
        expect(result, isNull);
      });

      test('5. passes user data as body', () async {
        final newUser = {'display_name': 'Brand New', 'firebase_uid': 'new-uid'};
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(_mockUserData()));

        await service.createUser(newUser);
        verify(
          mockServer.post<Map<String, dynamic>>(
            any,
            argThat(equals(newUser)),
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('searchUsers', () {
      test('1. returns list on success', () async {
        final data = [
          {'firebase_uid': 'u1', 'display_name': 'User 1'},
          {'firebase_uid': 'u2', 'display_name': 'User 2'},
        ];
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.searchUsers('test');
        expect(result.length, equals(2));
        expect(result.first['firebase_uid'], equals('u1'));
      });

      test('2. returns empty list on error', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Not found'));

        final result = await service.searchUsers('nothing');
        expect(result, isEmpty);
      });

      test('3. returns empty list on exception', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Search error'));

        final result = await service.searchUsers('error');
        expect(result, isEmpty);
      });

      test('4. includes query param in URL', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success([]));

        await service.searchUsers('myquery');
        verify(
          mockServer.get<List<dynamic>>(
            argThat(contains('q=myquery')),
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('5. returns empty list when response data is null', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(statusCode: 500));

        final result = await service.searchUsers('q');
        expect(result, isEmpty);
      });

      test('6. returns all items in list', () async {
        final data = List.generate(
          5,
          (i) => {'firebase_uid': 'uid-$i', 'display_name': 'User $i'},
        );
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.searchUsers('user');
        expect(result.length, equals(5));
      });
    });
  });
}
