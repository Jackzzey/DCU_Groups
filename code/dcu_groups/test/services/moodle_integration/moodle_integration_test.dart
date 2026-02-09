import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_result.dart';
import 'package:dcu_groups/services/db/models/user.dart' as user_model;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';

import 'moodle_integration_test_data.dart';

@GenerateNiceMocks([
  MockSpec<Server>(),
  MockSpec<AuthService>(),
  MockSpec<firebase_auth.User>(as: #MockFirebaseUser),
  MockSpec<user_model.UserModel>(as: #MockUserModel),
  MockSpec<UserNotifier>(as: #MockServerUserNotifier),
])
import 'moodle_integration_test.mocks.dart';

void main() {
  group('verifyTicket', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();

      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });

    test('returns success with user data when ticket is valid', () async {
      const ticket = 'valid-ticket-123';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.success(
          ticketVerificationSuccess,
        ),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isTrue);
      expect(result.data, equals(ticketVerificationSuccess));
      expect(result.error, isNull);
      expect(result.data?['status'], equals('success'));
      expect(result.data?['user'], isNotNull);
      expect(result.data?['user']['id'], equals('2'));
      expect(result.data?['user']['username'], equals('john'));
      verify(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).called(1);
    });

    test('returns error when ticket is invalid or expired (403)', () async {
      const ticket = 'invalid-ticket';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.error(
          statusCode: 403,
          message: '{"error": "Invalid or expired auth ticket"}',
        ),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.data, isNull);
      expect(result.error, isNotNull);
      expect(result.error!.contains('Invalid or expired auth ticket'), isTrue);
    });

    test('returns error when server returns ApiResponse.error()', () async {
      const ticket = 'server-error-ticket';
      const errorMessage = 'Server error occurred';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async =>
            ApiResponse<Map<String, dynamic>>.error(message: errorMessage),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.data, isNull);
      expect(result.error, isNotNull);
      expect(result.error!.contains(errorMessage), isTrue);
    });

    test('handles server throwing exception', () async {
      const ticket = 'test-ticket';
      const exceptionMessage = 'Network error';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenThrow(Exception(exceptionMessage));
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.data, isNull);
      expect(result.error, isNotNull);
      expect(result.error!.contains(exceptionMessage), isTrue);
    });

    test(
      'returns current user data when already logged in (no ticket)',
      () async {
        const ticket = '';
        when(
          mockServer.get<Map<String, dynamic>>(
            '/local/redirector/api.php?ticket=',
            base: BaseUrl.moodle,
          ),
        ).thenAnswer(
          (_) async =>
              ApiResponse<Map<String, dynamic>>.success(currentUserResponse),
        );
        final result = await moodleService.verifyTicket('');
        expect(result.ok, isTrue);
        expect(result.data, equals(currentUserResponse));
        expect(result.data?['status'], equals('success'));
        expect(result.data?['user'], isNotNull);
        expect(result.data?['user']['id'], equals('3'));
      },
    );

    test('handles empty response body', () async {
      const ticket = 'empty-response-ticket';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.error(
          message: "Expected data but body was empty.",
        ),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, isNotNull);
      expect(
        result.error!.contains('Expected data but body was empty'),
        isTrue,
      );
    });

    test('handles malformed JSON response', () async {
      const ticket = 'malformed-ticket';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.error(
          message: "Parsing error: Invalid JSON",
        ),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, isNotNull);
      expect(result.error!.contains('Parsing error'), isTrue);
    });

    test('verifies correct endpoint and parameters are used', () async {
      const ticket = 'test-ticket-param';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.success(
          ticketVerificationSuccess,
        ),
      );
      await moodleService.verifyTicket(ticket);
      verify(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=$ticket',
          base: BaseUrl.moodle,
        ),
      ).called(1);

      verifyNoMoreInteractions(mockServer);
    });

    test('handles login required response', () async {
      const ticket = '';
      when(
        mockServer.get<Map<String, dynamic>>(
          '/local/redirector/api.php?ticket=',
          base: BaseUrl.moodle,
        ),
      ).thenAnswer(
        (_) async => ApiResponse<Map<String, dynamic>>.error(
          statusCode: 403,
          message: "Invalid or expired auth ticket",
        ),
      );
      final result = await moodleService.verifyTicket('');
      expect(result.ok, isFalse);
      expect(result.error, isNotNull);
      expect(result.error!.contains('Invalid or expired auth ticket'), isTrue);
    });
  });

  group('syncUserWithMoodle', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MockUserModel mockUser;
    late MockFirebaseUser mockFirebaseUser;
    late MoodleService moodleService;
    late MockServerUserNotifier mockServerUserNotifier;

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      mockUser = MockUserModel();
      mockFirebaseUser = MockFirebaseUser();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
      mockServerUserNotifier = MockServerUserNotifier();

      when(mockAuth.serverUserNotifier).thenReturn(mockServerUserNotifier);
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
      reset(mockUser);
    });

    test('updates user.moodleId when moodle data has int id', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "Computer Science",
        year: 3,
        courses: [],
      );

      when(mockUser.academic).thenReturn(academic);
      when(
        mockUser.toJson(),
      ).thenAnswer((_) => {'academic_profile': mockUser.academic.toJson()});
      when(mockUser.copyWith(academic: anyNamed('academic'))).thenAnswer((
        invocation,
      ) {
        final newAcademic =
            invocation.namedArguments[#academic] as user_model.AcademicProfile;
        when(mockUser.academic).thenReturn(newAcademic);
        return mockUser;
      });
      when(mockUser.academic = any).thenAnswer((invocation) {
        final newProfile =
            invocation.positionalArguments[0] as user_model.AcademicProfile;
        when(mockUser.academic).thenReturn(newProfile);
      });

      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      when(mockAuth.getIdToken()).thenAnswer((_) async => 'fake-token');

      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.success(patchSuccessResponse));

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithIntId,
      );

      expect(result.ok, isTrue);
      expect(mockUser.academic.moodleId, equals(2));
      verify(
        mockServer.patch<Map<String, dynamic>>(
          "/api/users/me/",
          any,
          headers: argThat(
            containsPair('Authorization', 'Bearer fake-token'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('updates user.moodleId when moodle data has string id', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "CS",
        year: 1,
        courses: [],
      );

      when(mockUser.academic).thenReturn(academic);
      when(
        mockUser.toJson(),
      ).thenAnswer((_) => {'academic_profile': mockUser.academic.toJson()});
      when(mockUser.copyWith(academic: anyNamed('academic'))).thenAnswer((
        invocation,
      ) {
        final newAcademic =
            invocation.namedArguments[#academic] as user_model.AcademicProfile;
        when(mockUser.academic).thenReturn(newAcademic);
        return mockUser;
      });
      when(mockUser.academic = any).thenAnswer((invocation) {
        final newProfile =
            invocation.positionalArguments[0] as user_model.AcademicProfile;
        when(mockUser.academic).thenReturn(newProfile);
      });

      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      when(mockAuth.getIdToken()).thenAnswer((_) async => 'fake-token');

      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.success(patchSuccessResponse));

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithStringId,
      );
      expect(result.ok, isTrue);
      expect(mockUser.academic.moodleId, equals(2));
    });

    test('does not update moodleId when user.id is missing', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "CS",
        year: 1,
        courses: [],
      );
      when(mockUser.academic).thenReturn(academic);
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithoutId,
      );

      expect(result.ok, isTrue);
      expect(mockUser.academic.moodleId, isNull);
      verifyNever(
        mockServer.patch(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('handles invalid id string (non-numeric) by exiting early', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "CS",
        year: 1,
        courses: [],
      );
      when(mockUser.academic).thenReturn(academic);
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      final badMoodleData = {
        "user": {"id": "not_an_int"},
      };

      final result = await moodleService.syncUserWithMoodle(badMoodleData);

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

    test('skips update when auth.user is null', () async {
      when(mockAuth.user).thenReturn(null);
      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithIntId,
      );
      expect(result.ok, isTrue);
      verifyNever(mockAuth.fetchServerUser(any));
    });

    test('skips update when fetchServerUser returns null', () async {
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => null);

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithIntId,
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

    test('returns error when server patch fails', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "CS",
        year: 1,
        courses: [],
      );
      when(mockUser.academic).thenReturn(academic);
      when(mockUser.toJson()).thenReturn(serverUserJson);
      when(
        mockUser.copyWith(academic: anyNamed('academic')),
      ).thenReturn(mockUser);
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      when(mockAuth.getIdToken()).thenAnswer((_) async => 'fake-token');

      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(message: "Failed to patch user"),
      );

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithIntId,
      );

      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to patch user'));
    });

    test('handles getIdToken throwing exception', () async {
      final academic = user_model.AcademicProfile(
        moodleId: null,
        degree: "CS",
        year: 1,
        courses: [],
      );
      when(mockUser.academic).thenReturn(academic);
      when(mockUser.toJson()).thenReturn(serverUserJson);
      when(
        mockUser.copyWith(academic: anyNamed('academic')),
      ).thenReturn(mockUser);
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      when(mockAuth.getIdToken()).thenThrow(Exception('Token error'));

      final result = await moodleService.syncUserWithMoodle(
        moodleDataWithIntId,
      );

      expect(result.ok, isFalse);
      expect(result.error, contains('Token error'));
    });

    test('preserves existing academic fields when updating moodleId', () async {
      final existingAcademic = user_model.AcademicProfile(
        moodleId: null,
        degree: "Computer Science",
        year: 3,
        courses: [
          user_model.Course(code: "CSC1049", name: "SE", semester: "S2024"),
        ],
      );

      when(mockUser.academic).thenReturn(existingAcademic);
      when(mockUser.toJson()).thenAnswer((_) {
        return {"academic_profile": mockUser.academic.toJson()};
      });

      when(mockUser.academic = any).thenAnswer((invocation) {
        final newProfile =
            invocation.positionalArguments[0] as user_model.AcademicProfile;
        when(mockUser.academic).thenReturn(newProfile);
      });

      when(mockUser.copyWith(academic: anyNamed('academic'))).thenAnswer((
        invocation,
      ) {
        final newAcademic =
            invocation.namedArguments[#academic] as user_model.AcademicProfile;
        return mockUser;
      });

      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);
      when(mockAuth.getIdToken()).thenAnswer((_) async => 'fake-token');

      await moodleService.syncUserWithMoodle(moodleDataWithIntId);

      expect(mockUser.academic.moodleId, equals(2));
      expect(mockUser.academic.degree, equals("Computer Science"));
      expect(mockUser.academic.courses.length, equals(1));

      final capturedArgs =
          verify(
                mockServer.patch<Map<String, dynamic>>(
                  "/api/users/me/",
                  captureAny,
                  headers: anyNamed('headers'),
                  base: anyNamed('base'),
                ),
              ).captured.first
              as Map<String, dynamic>;

      final academicJson = capturedArgs['academic_profile'];
      expect(academicJson['moodle_id'], equals(2));
      expect(academicJson['degree'], equals("Computer Science"));
      expect(academicJson['courses'], isNotEmpty);
      expect(academicJson['courses'][0]['code'], equals("CSC1049"));
    });

    test('handles moodle data without user object', () async {
      when(mockUser.academic).thenReturn(
        user_model.AcademicProfile(
          moodleId: null,
          degree: "CS",
          year: 1,
          courses: [],
        ),
      );
      when(mockAuth.user).thenReturn(mockFirebaseUser);
      when(mockAuth.fetchServerUser(any)).thenAnswer((_) async => mockUser);

      final result = await moodleService.syncUserWithMoodle({
        "status": "success",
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
  });
  group('MoodleResult', () {
    test('ok returns true when error is null', () {
      final result = MoodleResult(data: 'test');
      expect(result.ok, isTrue);
    });

    test('ok returns false when error is not null', () {
      final result = MoodleResult(error: 'error');
      expect(result.ok, isFalse);
    });

    test('can be created with only data', () {
      final result = MoodleResult(data: 'data');
      expect(result.data, 'data');
      expect(result.error, isNull);
      expect(result.ok, isTrue);
    });

    test('can be created with only error', () {
      final result = MoodleResult(error: 'error');
      expect(result.data, isNull);
      expect(result.error, 'error');
      expect(result.ok, isFalse);
    });

    test('handles both data and error (though unusual)', () {
      final result = MoodleResult(data: 'data', error: 'error');
      expect(result.data, 'data');
      expect(result.error, 'error');
      expect(result.ok, isFalse);
    });

    test('type inference works correctly', () {
      final stringResult = MoodleResult<String>(data: 'string');
      final mapResult = MoodleResult<Map<String, dynamic>>(
        data: {'key': 'value'},
      );
      final listResult = MoodleResult<List<int>>(data: [1, 2, 3]);

      expect(stringResult.data, isA<String>());
      expect(mapResult.data, isA<Map<String, dynamic>>());
      expect(listResult.data, isA<List<int>>());
    });
  });
}
