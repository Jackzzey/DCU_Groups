import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/db_friend.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([MockSpec<Server>(), MockSpec<AuthService>()])
import 'friend_database_test.mocks.dart';

const String _mockToken = 'fake-token-friend-db-xyz';

void main() {
  group('FriendDatabaseService', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late FriendDatabaseService service;

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      service = FriendDatabaseService(server: mockServer, auth: mockAuth);
      when(mockAuth.getIdToken()).thenAnswer((_) async => _mockToken);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });

    group('getFriends', () {
      test('1. returns list on success', () async {
        final data = [
          {'firebase_uid': 'f1', 'display_name': 'Friend 1'},
          {'firebase_uid': 'f2', 'display_name': 'Friend 2'},
        ];
        when(
          mockServer.get<List<dynamic>>(
            '/api/users/me/friends/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.getFriends();
        expect(result.length, equals(2));
        expect(result.first['firebase_uid'], equals('f1'));
      });

      test('2. returns empty list on error', () async {
        when(
          mockServer.get<List<dynamic>>(
            '/api/users/me/friends/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Unauthorized'));

        final result = await service.getFriends();
        expect(result, isEmpty);
      });

      test('3. returns empty list on exception', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Network error'));

        final result = await service.getFriends();
        expect(result, isEmpty);
      });

      test('4. calls correct URL', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success([]));

        await service.getFriends();
        verify(
          mockServer.get<List<dynamic>>(
            '/api/users/me/friends/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('removeFriend', () {
      test('1. returns true on success', () async {
        when(
          mockServer.delete<dynamic>(
            '/api/users/me/friends/uid-1/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        final result = await service.removeFriend('uid-1');
        expect(result, isTrue);
      });

      test('2. returns false on error', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Not found'));

        final result = await service.removeFriend('uid-bad');
        expect(result, isFalse);
      });

      test('3. calls correct URL with uid', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        await service.removeFriend('friend-uid');
        verify(
          mockServer.delete<dynamic>(
            '/api/users/me/friends/friend-uid/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('4. includes Authorization header', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        await service.removeFriend('some-uid');
        verify(
          mockServer.delete<dynamic>(
            any,
            headers: argThat(
              containsPair('Authorization', 'Bearer $_mockToken'),
              named: 'headers',
            ),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('sendFriendRequest', () {
      test('1. returns data on success', () async {
        final data = {'id': 1, 'status': 'pending'};
        when(
          mockServer.post<Map<String, dynamic>>(
            '/api/friend-requests/send/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.sendFriendRequest('to-uid');
        expect(result, isNotNull);
        expect(result?['status'], equals('pending'));
      });

      test('2. returns null on error', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Already friends'));

        final result = await service.sendFriendRequest('bad-uid');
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
        ).thenAnswer((_) async => ApiResponse.success({'id': 1}));

        await service.sendFriendRequest('target-uid');
        verify(
          mockServer.post<Map<String, dynamic>>(
            '/api/friend-requests/send/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('4. sends correct body with to_user_firebase_uid', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success({'id': 1}));

        await service.sendFriendRequest('target-xyz');
        verify(
          mockServer.post<Map<String, dynamic>>(
            any,
            argThat(containsPair('to_user_firebase_uid', 'target-xyz')),
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });

      test('5. returns null on exception', () async {
        when(
          mockServer.post<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Connection refused'));

        final result = await service.sendFriendRequest('uid');
        expect(result, isNull);
      });
    });

    group('acceptFriendRequest', () {
      test('1. returns true on success', () async {
        when(
          mockServer.post<dynamic>(
            '/api/friend-requests/5/accept/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        final result = await service.acceptFriendRequest(5);
        expect(result, isTrue);
      });

      test('2. returns false on error', () async {
        when(
          mockServer.post<dynamic>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Not found'));

        final result = await service.acceptFriendRequest(99);
        expect(result, isFalse);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.post<dynamic>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        await service.acceptFriendRequest(7);
        verify(
          mockServer.post<dynamic>(
            '/api/friend-requests/7/accept/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('rejectFriendRequest', () {
      test('1. returns true on success', () async {
        when(
          mockServer.post<dynamic>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        final result = await service.rejectFriendRequest(3);
        expect(result, isTrue);
      });

      test('2. returns false on error', () async {
        when(
          mockServer.post<dynamic>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Error'));

        final result = await service.rejectFriendRequest(3);
        expect(result, isFalse);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.post<dynamic>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        await service.rejectFriendRequest(4);
        verify(
          mockServer.post<dynamic>(
            '/api/friend-requests/4/reject/',
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('cancelFriendRequest', () {
      test('1. returns true on success', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        final result = await service.cancelFriendRequest(2);
        expect(result, isTrue);
      });

      test('2. returns false on error', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Error'));

        final result = await service.cancelFriendRequest(2);
        expect(result, isFalse);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.delete<dynamic>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.ok());

        await service.cancelFriendRequest(6);
        verify(
          mockServer.delete<dynamic>(
            '/api/friend-requests/6/cancel/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('getReceivedFriendRequests', () {
      test('1. returns list on success', () async {
        final data = [
          {'id': 1, 'status': 'pending', 'from_user': 'uid-a'},
        ];
        when(
          mockServer.get<List<dynamic>>(
            '/api/friend-requests/received/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.getReceivedFriendRequests();
        expect(result.length, equals(1));
        expect(result.first['status'], equals('pending'));
      });

      test('2. returns empty list on error', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Error'));

        final result = await service.getReceivedFriendRequests();
        expect(result, isEmpty);
      });

      test('3. returns empty list on exception', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenThrow(Exception('Timeout'));

        final result = await service.getReceivedFriendRequests();
        expect(result, isEmpty);
      });

      test('4. calls correct URL', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success([]));

        await service.getReceivedFriendRequests();
        verify(
          mockServer.get<List<dynamic>>(
            '/api/friend-requests/received/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });

    group('getSentFriendRequests', () {
      test('1. returns list on success', () async {
        final data = [
          {'id': 2, 'status': 'pending', 'to_user': 'uid-b'},
        ];
        when(
          mockServer.get<List<dynamic>>(
            '/api/friend-requests/sent/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success(data));

        final result = await service.getSentFriendRequests();
        expect(result.length, equals(1));
      });

      test('2. returns empty list on error', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.error(message: 'Error'));

        final result = await service.getSentFriendRequests();
        expect(result, isEmpty);
      });

      test('3. calls correct URL', () async {
        when(
          mockServer.get<List<dynamic>>(
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer((_) async => ApiResponse.success([]));

        await service.getSentFriendRequests();
        verify(
          mockServer.get<List<dynamic>>(
            '/api/friend-requests/sent/',
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).called(1);
      });
    });
  });
}
