import 'dart:math';

import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_sync.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([
  MockSpec<Server>(),
  MockSpec<AuthService>(),
  MockSpec<UserNotifier>(),
  MockSpec<firebase_auth.User>(as: #MockFirebaseUser),
])
import 'moodle_sync_test.mocks.dart';

String _rndStr(int len) => String.fromCharCodes(
  Iterable.generate(len, (_) => 97 + Random().nextInt(26)),
);
int _rndId() => Random().nextInt(9000) + 100;

const String _mockToken = 'fake-token-sync-xyz';

Map<String, dynamic> _ticketSuccess() => {
  'status': 'success',
  'user': {
    'id': '${_rndId()}',
    'username': _rndStr(6),
    'email': '${_rndStr(5)}@mail.dcu.ie',
    'fullname': '${_rndStr(5)} ${_rndStr(7)}',
  },
};

Map<String, dynamic> _moodleUserData({required dynamic id}) => {
  'status': 'success',
  'user': {'id': id, 'username': _rndStr(6)},
};

UserModel _makeUser() {
  final avail = Availability(
    days: [Weekday.mon],
    timeRange: const TimeRange(startHour: 9, endHour: 17),
  );
  final study = StudyProfile(
    style: StudyStyle.mixed,
    focus: 0.5,
    collaboration: 0.5,
    urgency: 0.5,
    availability: avail,
  );
  const role = GroupRoleProfile(
    leadership: 0.5,
    collaboration: 0.5,
    creativity: 0.5,
    reliability: 0.5,
  );
  return UserModel(
    firebaseUid: 'uid-sync-test',
    displayName: 'Sync Test User',
    moodleId: null,
    degree: 'Computer Science',
    year: 2,
    study: study,
    groupDynamic: role,
  );
}


void main() {
  group('verifyTicket', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleSyncService service;

    String moodleUrl(String ticket) =>
        '/local/redirector/api.php?ticket=$ticket';

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      service = MoodleSyncService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });

    test('1. returns success with user data when ticket is valid', () async {
      final ticket = 'valid-${_rndStr(5)}';
      final data = _ticketSuccess();

      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => ApiResponse.success(data));

      final result = await service.verifyTicket(ticket);

      expect(result.ok, isTrue);
      expect(result.data?['user']['id'], equals(data['user']['id']));
      verify(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).called(1);
    });

    test('2. returns success when ticket is empty (already logged in)', () async {
      final data = _ticketSuccess();
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(''),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => ApiResponse.success(data));

      final result = await service.verifyTicket('');
      expect(result.ok, isTrue);
      expect(result.data?['user']['id'], equals(data['user']['id']));
    });

    test('3. returns error on 403 invalid ticket', () async {
      final ticket = 'invalid-${_rndId()}';
      const msg = 'Invalid or expired auth ticket';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(statusCode: 403, message: msg),
      );

      final result = await service.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains(msg));
    });

    test('4. returns error on generic server error', () async {
      final ticket = 'err-${_rndStr(4)}';
      const msg = 'Internal server error';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => ApiResponse.error(message: msg));

      final result = await service.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains(msg));
    });

    test('5. returns error when server throws exception', () async {
      final ticket = 'ex-${_rndId()}';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenThrow(Exception('Network failure'));

      final result = await service.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains('Network failure'));
    });

    test('6. returns error when response data is null', () async {
      final ticket = 'null-${_rndStr(3)}';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => ApiResponse.error(message: 'Empty response'));

      final result = await service.verifyTicket(ticket);
      expect(result.ok, isFalse);
    });

    test('7. calls correct endpoint with exact ticket value', () async {
      final ticket = 'params-test-${_rndId()}';
      final data = _ticketSuccess();
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => ApiResponse.success(data));

      await service.verifyTicket(ticket);
      verify(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).called(1);
      verifyNoMoreInteractions(mockServer);
    });

    test('8. handles login required response (empty ticket with 403)', () async {
      const msg = 'Invalid or expired auth ticket';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(''),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(statusCode: 403, message: msg),
      );

      final result = await service.verifyTicket('');
      expect(result.ok, isFalse);
      expect(result.error, contains(msg));
    });
  });

  group('syncUserWithMoodle', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MockUserNotifier mockNotifier;
    late MockFirebaseUser mockFirebaseUser;
    late MoodleSyncService service;

    void stubAuth({bool hasFirebase = true, bool hasServerUser = true}) {
      when(mockAuth.user).thenReturn(hasFirebase ? mockFirebaseUser : null);
      when(mockAuth.fetchServerUser(any)).thenAnswer(
        (_) async => hasServerUser ? _makeUser() : null,
      );
      when(mockAuth.getIdToken()).thenAnswer((_) async => _mockToken);
      when(mockAuth.serverUserNotifier).thenReturn(mockNotifier);
    }

    void stubPatch({bool ok = true, String? msg}) {
      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer(
        (_) async => ok
            ? ApiResponse.success(<String, dynamic>{'status': 'ok'})
            : ApiResponse.error(message: msg ?? 'Patch failed'),
      );
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      mockNotifier = MockUserNotifier();
      mockFirebaseUser = MockFirebaseUser();
      service = MoodleSyncService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
      reset(mockNotifier);
    });

    test('1. updates user.moodleId when moodle data has int id', () async {
      final mId = _rndId();
      stubAuth();
      stubPatch();

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: mId),
      );
      expect(result.ok, isTrue);
      verify(mockAuth.serverUserNotifier).called(greaterThanOrEqualTo(1));
    });

    test('2. updates user.moodleId when moodle data has string numeric id',
        () async {
      final mId = _rndId();
      stubAuth();
      stubPatch();

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: '$mId'),
      );
      expect(result.ok, isTrue);
    });

    test('3. skips update and returns ok when moodle user id is missing',
        () async {
      stubAuth();

      final result = await service.syncUserWithMoodle({
        'status': 'success',
        'user': <String, dynamic>{},
      });
      expect(result.ok, isTrue);
      verifyNever(
        mockServer.patch(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('4. skips update when id is a non-numeric string', () async {
      stubAuth();

      final result = await service.syncUserWithMoodle({
        'user': {'id': 'not_a_number'},
      });
      expect(result.ok, isTrue);
      verifyNever(
        mockServer.patch(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('5. skips update when auth.user is null', () async {
      stubAuth(hasFirebase: false);

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: _rndId()),
      );
      expect(result.ok, isTrue);
      verifyNever(mockAuth.fetchServerUser(any));
    });

    test('6. skips update when fetchServerUser returns null', () async {
      stubAuth(hasServerUser: false);

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: _rndId()),
      );
      expect(result.ok, isTrue);
      verifyNever(
        mockServer.patch(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('7. returns error when server PATCH fails', () async {
      stubAuth();
      stubPatch(ok: false, msg: 'Failed to patch user');

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: _rndId()),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to patch user'));
    });

    test('8. returns error when getIdToken throws exception', () async {
      stubAuth();
      when(mockAuth.getIdToken()).thenThrow(Exception('Token error'));

      final result = await service.syncUserWithMoodle(
        _moodleUserData(id: _rndId()),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Token error'));
    });

    test('9. calls updateAcademicInfo on notifier after successful sync',
        () async {
      final mId = _rndId();
      stubAuth();
      stubPatch();

      await service.syncUserWithMoodle(_moodleUserData(id: mId));

      verify(
        mockNotifier.updateAcademicInfo(moodleId: mId),
      ).called(1);
    });

    test('10. patches correct URL with Authorization header', () async {
      final mId = _rndId();
      stubAuth();
      stubPatch();

      await service.syncUserWithMoodle(_moodleUserData(id: mId));

      verify(
        mockServer.patch<Map<String, dynamic>>(
          '/api/users/me/',
          any,
          headers: argThat(
            containsPair('Authorization', 'Bearer $_mockToken'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('11. skips update when moodle data has no user key', () async {
      stubAuth();

      final result = await service.syncUserWithMoodle({'status': 'success'});
      expect(result.ok, isTrue);
      verifyNever(
        mockServer.patch(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('12. handles numeric (non-int num) id correctly', () async {
      stubAuth();
      stubPatch();

      final result = await service.syncUserWithMoodle({
        'user': {'id': 123.0},
      });
      expect(result.ok, isTrue);
    });
  });

  group('MoodleResult', () {
    test('1. ok is true when error is null', () {
      expect(MoodleResult(data: 'x').ok, isTrue);
    });

    test('2. ok is false when error is set', () {
      expect(MoodleResult(error: 'oops').ok, isFalse);
    });

    test('3. data is accessible when set', () {
      final r = MoodleResult(data: 'hello');
      expect(r.data, 'hello');
      expect(r.error, isNull);
    });

    test('4. error is accessible when set', () {
      final r = MoodleResult(error: 'bad');
      expect(r.error, 'bad');
      expect(r.data, isNull);
    });

    test('5. ok is false when both data and error are set', () {
      final r = MoodleResult(data: 'd', error: 'e');
      expect(r.ok, isFalse);
    });

    test('6. generic type inference works for List, Map, and String', () {
      final s = MoodleResult<String>(data: 'str');
      final m = MoodleResult<Map<String, dynamic>>(data: {'k': 'v'});
      final l = MoodleResult<List<int>>(data: [1, 2, 3]);
      expect(s.data, isA<String>());
      expect(m.data, isA<Map<String, dynamic>>());
      expect(l.data, isA<List<int>>());
    });
  });
}
