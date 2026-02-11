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

    String moodleUrl(String ticket) =>
        '/local/redirector/api.php?ticket=$ticket';

    void stubMoodleGet(
      String ticket,
      ApiResponse<Map<String, dynamic>> response,
    ) {
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });

    test('1. returns success with user data when ticket is valid', () async {
      final ticket = 'valid-${randomStr(5)}';
      final mockResponseData = createTicketSuccessResponse();

      stubMoodleGet(ticket, ApiResponse.success(mockResponseData));

      final result = await moodleService.verifyTicket(ticket);

      expect(result.ok, isTrue);
      expect(result.data, equals(mockResponseData));
      expect(
        result.data?['user']['id'],
        equals(mockResponseData['user']['id']),
      );

      verify(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).called(1);
    });

    test(
      '2. returns current user data when already logged in (no ticket)',
      () async {
        final mockResponseData = createCurrentUserResponse();
        stubMoodleGet('', ApiResponse.success(mockResponseData));
        final result = await moodleService.verifyTicket('');
        expect(result.ok, isTrue);
        expect(result.data, equals(mockResponseData));
        expect(
          result.data?['user']['id'],
          equals(mockResponseData['user']['id']),
        );
      },
    );

    test('3. returns error when ticket is invalid or expired (403)', () async {
      final ticket = 'invalid-${randomId()}';
      const errorMsg = 'Invalid or expired auth ticket';
      stubMoodleGet(
        ticket,
        ApiResponse.error(statusCode: 403, message: '{"error": "$errorMsg"}'),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMsg));
    });

    test('4. returns error when server returns generic error', () async {
      final ticket = 'err-${randomStr(4)}';
      final errorMessage = 'Server error ${randomId()}';
      stubMoodleGet(ticket, ApiResponse.error(message: errorMessage));
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMessage));
    });

    test('5. handles server throwing exception', () async {
      final ticket = 'ex-${randomId()}';
      final exceptionMessage = 'Network failure ${randomStr(3)}';
      when(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).thenThrow(Exception(exceptionMessage));
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains(exceptionMessage));
    });

    test('6. handles malformed JSON response', () async {
      final ticket = 'malformed-${randomStr(3)}';
      stubMoodleGet(
        ticket,
        ApiResponse.error(message: "Parsing error: Invalid JSON"),
      );
      final result = await moodleService.verifyTicket(ticket);
      expect(result.ok, isFalse);
      expect(result.error, contains('Parsing error'));
    });

    test('7. verifies correct endpoint and parameters are used', () async {
      final ticket = 'verify-params-${randomId()}';
      final mockResponseData = createTicketSuccessResponse();
      stubMoodleGet(ticket, ApiResponse.success(mockResponseData));
      await moodleService.verifyTicket(ticket);
      verify(
        mockServer.get<Map<String, dynamic>>(
          moodleUrl(ticket),
          base: BaseUrl.moodle,
        ),
      ).called(1);

      verifyNoMoreInteractions(mockServer);
    });
    test(
      '8. handles login required response (empty ticket with 403)',
      () async {
        const ticket = '';
        const errorMsg = "Invalid or expired auth ticket";
        stubMoodleGet(
          ticket,
          ApiResponse.error(statusCode: 403, message: errorMsg),
        );
        final result = await moodleService.verifyTicket(ticket);
        expect(result.ok, isFalse);
        expect(result.error, isNotNull);
        expect(result.error, contains(errorMsg));
      },
    );
  });
  group('syncUserWithMoodle', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MockUserModel mockUser;
    late MockFirebaseUser mockFirebaseUser;
    late MoodleService moodleService;
    late MockServerUserNotifier mockServerUserNotifier;

    void setupUserMock(user_model.AcademicProfile initialProfile) {
      var currentProfile = initialProfile;
      when(mockUser.academic).thenAnswer((_) => currentProfile);
      when(mockUser.copyWith(academic: anyNamed('academic'))).thenAnswer((inv) {
        currentProfile =
            inv.namedArguments[#academic] as user_model.AcademicProfile;
        return mockUser;
      });
      when(mockUser.academic = any).thenAnswer((inv) {
        currentProfile =
            inv.positionalArguments[0] as user_model.AcademicProfile;
      });
      when(
        mockUser.toJson(),
      ).thenAnswer((_) => {'academic_profile': currentProfile.toJson()});
    }

    void stubAuthChain({bool hasFirebase = true, bool hasServerRecord = true}) {
      when(mockAuth.user).thenReturn(hasFirebase ? mockFirebaseUser : null);
      when(
        mockAuth.fetchServerUser(any),
      ).thenAnswer((_) async => hasServerRecord ? mockUser : null);
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      mockUser = MockUserModel();
      mockFirebaseUser = MockFirebaseUser();
      mockServerUserNotifier = MockServerUserNotifier();

      when(mockAuth.serverUserNotifier).thenReturn(mockServerUserNotifier);
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
      reset(mockUser);
    });
    test('1. updates user.moodleId when moodle data has int id', () async {
      final mId = randomId();
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(createPatchSuccessResponse(mId)),
      );
      final result = await moodleService.syncUserWithMoodle(
        createMoodleUserData(id: mId),
      );
      expect(result.ok, isTrue);
      expect(mockUser.academic.moodleId, equals(mId));
    });

    test('2. updates user.moodleId when moodle data has string id', () async {
      final mId = randomId();
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
      when(
        mockServer.patch<Map<String, dynamic>>(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(createPatchSuccessResponse(mId)),
      );
      final result = await moodleService.syncUserWithMoodle(
        createMoodleUserData(id: "$mId"),
      );
      expect(result.ok, isTrue);
      expect(mockUser.academic.moodleId, equals(mId));
    });

    test('3. does not update moodleId when user.id is missing', () async {
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
      final result = await moodleService.syncUserWithMoodle({
        "status": "success",
        "user": {},
      });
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

    test(
      '4. handles invalid id string (non-numeric) by exiting early',
      () async {
        setupUserMock(createMockAcademicProfile());
        stubAuthChain();
        final result = await moodleService.syncUserWithMoodle({
          "user": {"id": "not_an_int"},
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
      },
    );

    test('5. skips update when auth.user is null', () async {
      stubAuthChain(hasFirebase: false);
      final result = await moodleService.syncUserWithMoodle(
        createMoodleUserData(id: 123),
      );
      expect(result.ok, isTrue);
      verifyNever(mockAuth.fetchServerUser(any));
    });

    test('6. skips update when fetchServerUser returns null', () async {
      stubAuthChain(hasServerRecord: false);
      final result = await moodleService.syncUserWithMoodle(
        createMoodleUserData(id: 123),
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

    test('7. returns error when server patch fails', () async {
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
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
        createMoodleUserData(id: 123),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to patch user'));
    });

    test('8. handles getIdToken throwing exception', () async {
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
      when(mockAuth.getIdToken()).thenThrow(Exception('Token error'));
      final result = await moodleService.syncUserWithMoodle(
        createMoodleUserData(id: 123),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Token error'));
    });

    test(
      '9. preserves existing academic fields when updating moodleId',
      () async {
        final mId = randomId();
        final profile = createMockAcademicProfile();
        setupUserMock(profile);
        stubAuthChain();
        when(
          mockServer.patch<Map<String, dynamic>>(
            any,
            any,
            headers: anyNamed('headers'),
            base: anyNamed('base'),
          ),
        ).thenAnswer(
          (_) async => ApiResponse.success(createPatchSuccessResponse(mId)),
        );
        await moodleService.syncUserWithMoodle(createMoodleUserData(id: mId));
        expect(mockUser.academic.moodleId, equals(mId));
        expect(mockUser.academic.degree, equals(profile.degree));
        expect(
          mockUser.academic.courses.length,
          equals(profile.courses.length),
        );
        final captured =
            verify(
                  mockServer.patch<Map<String, dynamic>>(
                    any,
                    captureAny,
                    headers: anyNamed('headers'),
                    base: anyNamed('base'),
                  ),
                ).captured.first
                as Map<String, dynamic>;
        expect(captured['academic_profile']['degree'], equals(profile.degree));
      },
    );

    test('10. handles moodle data without user object', () async {
      setupUserMock(createMockAcademicProfile());
      stubAuthChain();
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
  group('getUserCourse', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;

    void stubCourseGet(int id, ApiResponse<Map<String, dynamic>> response) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);

      when(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$id",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });
    test('1. returns course data on success with randomized info', () async {
      final cId = randomId();
      final expectedData = createMockCourseData(cId);
      stubCourseGet(cId, ApiResponse.success(expectedData));
      final result = await moodleService.getUserCourse(courseId: cId);
      expect(result.ok, isTrue);
      expect(result.data, equals(expectedData));
      verify(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$cId",
          headers: argThat(
            containsPair('Authorization', 'Bearer $mockToken'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('2. returns error when server returns 404', () async {
      final cId = randomId();
      const errorMsg = 'Course not found';
      stubCourseGet(cId, ApiResponse.error(message: errorMsg, statusCode: 404));
      final result = await moodleService.getUserCourse(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMsg));
    });

    test(
      '3. returns error when response.ok is false with generic message',
      () async {
        final cId = randomId();
        stubCourseGet(
          cId,
          ApiResponse.error(message: 'Failed to fetch course'),
        );
        final result = await moodleService.getUserCourse(courseId: cId);
        expect(result.ok, isFalse);
        expect(result.error, contains('Failed to fetch course'));
      },
    );

    test('4. handles getIdToken exception', () async {
      final cId = randomId();
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth error'));
      final result = await moodleService.getUserCourse(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth error'));
      verifyNever(
        mockServer.get(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });

    test('5. handles server get exception during network failure', () async {
      final cId = randomId();
      final exceptionMsg = 'Network failure ${randomStr(3)}';
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception(exceptionMsg));
      final result = await moodleService.getUserCourse(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains(exceptionMsg));
    });
  });
  group('getUserCourses', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;
    void stubCoursesGet(ApiResponse<dynamic> response) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get(
          "/api/users/me/courses/",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });

    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });
    test('1. returns a list of courses on success', () async {
      final mockCourses = createCoursesSuccessResponse();
      stubCoursesGet(ApiResponse.success(mockCourses));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data?.length, equals(mockCourses.length));
      expect(
        result.data?.first['fullname'],
        equals(mockCourses.first['fullname']),
      );
      verify(
        mockServer.get(
          "/api/users/me/courses/",
          headers: argThat(
            containsPair('Authorization', 'Bearer $mockToken'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('2. wraps single Map response into a List', () async {
      final singleCourse = createMockCourseData(randomId());
      stubCoursesGet(ApiResponse.success(singleCourse));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data?.length, equals(1));
      expect(result.data?.first['id'], equals(singleCourse['id']));
    });

    test('3. returns error if data is unexpected type (String)', () async {
      stubCoursesGet(ApiResponse.success("unexpected string data"));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isFalse);
      expect(
        result.error,
        contains('Expected list or object but received String'),
      );
    });

    test('4. returns error when server response is not ok', () async {
      const errorMsg = 'Failed to fetch courses';
      stubCoursesGet(ApiResponse.error(message: errorMsg, statusCode: 500));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMsg));
    });

    test('5. handles network exceptions', () async {
      final exceptionMsg = 'Server unreachable ${randomStr(3)}';
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception(exceptionMsg));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains(exceptionMsg));
    });
    test('6. returns single-item list when API returns a Map', () async {
      final singleCourse = createMockCourseData(randomId());
      stubCoursesGet(ApiResponse.success(singleCourse));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(1));
      expect(result.data![0]['id'], equals(singleCourse['id']));
    });
    test(
      '7. returns error when API returns null or empty unexpected type',
      () async {
        stubCoursesGet(ApiResponse.success(null));
        final result = await moodleService.getUserCourses();
        expect(result.ok, isFalse);
        expect(result.error, contains('Failed to fetch courses'));
      },
    );
    test('8. returns error when response is ok but data is null', () async {
      stubCoursesGet(ApiResponse.success(null));
      final result = await moodleService.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch courses'));
    });
  });
  group('getUserCourseWithAssignments', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;

    void stubAssignmentsGet(
      int courseId,
      ApiResponse<Map<String, dynamic>> response,
    ) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$courseId/assignments",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });
    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });
    test('1. returns course with assignments on success', () async {
      final cId = randomId();
      final mockData = createCourseWithAssignmentsResponse(cId);
      stubAssignmentsGet(cId, ApiResponse.success(mockData));
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(cId));
      expect(result.data?['assignments'], isA<List>());
      expect(result.data?['assignments'], hasLength(3));
      verify(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$cId/assignments",
          headers: argThat(
            containsPair('Authorization', 'Bearer $mockToken'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
    test(
      '2. handles missing assignments key by returning empty list',
      () async {
        final cId = randomId();
        final incompleteData = {
          "id": cId,
          "fullname": "Incomplete Course Data",
        };
        stubAssignmentsGet(cId, ApiResponse.success(incompleteData));
        final result = await moodleService.getUserCourseWithAssignments(
          courseId: cId,
        );
        expect(result.ok, isTrue);
        expect(result.data?['assignments'], isNotNull);
        expect(result.data?['assignments'], isEmpty);
      },
    );

    test('3. returns error when server returns 404 Not Found', () async {
      final cId = randomId();
      const errorMsg = 'Course not found';
      stubAssignmentsGet(
        cId,
        ApiResponse.error(statusCode: 404, message: errorMsg),
      );
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMsg));
    });

    test('4. handles server 500 internal error', () async {
      final cId = randomId();
      stubAssignmentsGet(
        cId,
        ApiResponse.error(statusCode: 500, message: "Internal Server Error"),
      );
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Internal Server Error'));
    });
    for (var status in [404, 500]) {
      test(
        '5. [$status] handles $status error with no message by using fallback',
        () async {
          final cId = randomId();
          stubAssignmentsGet(
            cId,
            ApiResponse.error(statusCode: status, message: null),
          );

          final result = await moodleService.getUserCourseWithAssignments(
            courseId: cId,
          );

          expect(result.ok, isFalse);
          expect(result.error, contains('Failed to fetch assignments'));
        },
      );
    }
    test('6. handles getIdToken exception', () async {
      final cId = randomId();
      when(mockAuth.getIdToken()).thenThrow(Exception('Token fetch failed'));
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Token fetch failed'));
      verifyNever(
        mockServer.get(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });
    test('7. handles network throw in server.get', () async {
      final cId = randomId();
      final exceptionMsg = 'SocketException: Connection failed ${randomStr(3)}';
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception(exceptionMsg));
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Connection failed'));
    });
    test('7. returns error when response is ok but data is null', () async {
      final cId = randomId();
      stubAssignmentsGet(
        cId,
        ApiResponse.error(
          message: 'Failed to fetch assignments',
          statusCode: 200,
        ),
      );
      final result = await moodleService.getUserCourseWithAssignments(
        courseId: cId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch assignments'));
    });
  });
  group('getUserCourseAssignment', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;

    void stubAssignmentGet(
      int courseId,
      int assignmentId,
      ApiResponse<Map<String, dynamic>> response,
    ) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$courseId/assignments/$assignmentId",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });
    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });
    test('1. returns specific assignment on success', () async {
      final cId = randomId();
      final aId = randomId();
      final mockData = createMockAssignmentData(courseId: cId);
      mockData['id'] = aId;
      stubAssignmentGet(cId, aId, ApiResponse.success(mockData));
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(aId));
      expect(result.data?['course'], equals(cId));
      verify(
        mockServer.get<Map<String, dynamic>>(
          "/api/users/me/courses/$cId/assignments/$aId",
          headers: argThat(
            containsPair('Authorization', 'Bearer $mockToken'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });
    test('2. returns error when assignment does not exist (404)', () async {
      final cId = randomId();
      final aId = randomId();
      const errorMsg = 'Assignment not found';
      stubAssignmentGet(
        cId,
        aId,
        ApiResponse.error(statusCode: 404, message: errorMsg),
      );
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains(errorMsg));
    });
    for (var status in [404, 500]) {
      test(
        '3. [$status] handles null message from server with fallback for status $status',
        () async {
          final cId = randomId();
          final aId = randomId();

          stubAssignmentGet(
            cId,
            aId,
            ApiResponse.error(statusCode: status, message: null),
          );

          final result = await moodleService.getUserCourseAssignment(
            courseId: cId,
            assignmentId: aId,
          );

          expect(result.ok, isFalse);
          expect(result.error, contains('Failed to fetch assignment'));
        },
      );
    }
    test('4. handles server 500 internal error', () async {
      final cId = randomId();
      final aId = randomId();
      stubAssignmentGet(
        cId,
        aId,
        ApiResponse.error(statusCode: 500, message: "Internal Server Error"),
      );
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Internal Server Error'));
    });
    test('5. handles getIdToken exception (Auth Failure)', () async {
      final cId = randomId();
      final aId = randomId();
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failed'));
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failed'));
      verifyNever(
        mockServer.get(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      );
    });
    test('6. handles network throw (SocketException)', () async {
      final cId = randomId();
      final aId = randomId();
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception('Connection lost'));
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Connection lost'));
    });

    test('7. handles 200 OK with null data body', () async {
      final cId = randomId();
      final aId = randomId();
      stubAssignmentGet(
        cId,
        aId,
        ApiResponse.error(
          statusCode: 200,
          message: 'Failed to fetch assignment',
        ),
      );
      final result = await moodleService.getUserCourseAssignment(
        courseId: cId,
        assignmentId: aId,
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch assignment'));
    });
  });
  group('getUserActivities', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;
    void stubActivitiesGet(ApiResponse<dynamic> response) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get(
          "/api/users/me/activities",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });
    test('1. returns list of activities on success (List response)', () async {
      final mockActivities = createMockActivitiesList(3);
      stubActivitiesGet(ApiResponse.success(mockActivities));
      final result = await moodleService.getUserActivities();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(3));
      expect(result.data?.first['name'], startsWith('Assignment'));
    });
    test('2. normalizes single Map response into a List', () async {
      final singleActivity = createMockAssignmentData();
      stubActivitiesGet(ApiResponse.success(singleActivity));
      final result = await moodleService.getUserActivities();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(1));
      expect(result.data?.first['id'], equals(singleActivity['id']));
    });
    test(
      '3. returns empty list if data is an unexpected type (e.g., String)',
      () async {
        stubActivitiesGet(ApiResponse.success("unexpected string data"));
        final result = await moodleService.getUserActivities();
        expect(result.ok, isTrue);
        expect(result.data, isEmpty);
      },
    );
    for (var status in [404, 500]) {
      test(
        '4. handles $status error with null message by using fallback',
        () async {
          stubActivitiesGet(
            ApiResponse.error(statusCode: status, message: null),
          );
          final result = await moodleService.getUserActivities();
          expect(result.ok, isFalse);
          expect(result.error, contains('Failed to fetch activities'));
        },
      );
    }
    test('5. returns error when response is ok but data is null', () async {
      stubActivitiesGet(ApiResponse.error(statusCode: 200, message: null));
      final result = await moodleService.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch activities'));
    });

    test('6. handles getIdToken exception', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failure'));
      final result = await moodleService.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failure'));
    });

    test('7. handles server network exception', () async {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception('Network Timeout'));
      final result = await moodleService.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Network Timeout'));
    });
  });
  group('getUserCourseActivities', () {
    late MockServer mockServer;
    late MockAuthService mockAuth;
    late MoodleService moodleService;
    void stubCourseActivitiesGet(ApiResponse<dynamic> response) {
      when(mockAuth.getIdToken()).thenAnswer((_) async => mockToken);
      when(
        mockServer.get(
          "/api/users/me/courses/activities",
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => response);
    }

    setUp(() {
      mockServer = MockServer();
      mockAuth = MockAuthService();
      moodleService = MoodleService(server: mockServer, auth: mockAuth);
    });
    tearDown(() {
      reset(mockServer);
      reset(mockAuth);
    });
    test('1. returns list of activities on success (List response)', () async {
      final mockActivities = createMockActivitiesList(2);
      stubCourseActivitiesGet(ApiResponse.success(mockActivities));
      final result = await moodleService.getUserCourseActivities();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(2));
    });
    test('2. normalizes single Map response into a List', () async {
      final singleActivity = createMockAssignmentData();
      stubCourseActivitiesGet(ApiResponse.success(singleActivity));
      final result = await moodleService.getUserCourseActivities();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(1));
      expect(result.data?.first['id'], equals(singleActivity['id']));
    });
    test(
      '3. returns empty list if data is an unexpected type (e.g., int)',
      () async {
        stubCourseActivitiesGet(ApiResponse.success(123));
        final result = await moodleService.getUserCourseActivities();
        expect(result.ok, isTrue);
        expect(result.data, isEmpty);
      },
    );
    for (var status in [404, 500]) {
      test(
        '4. handles $status error with no message by using fallback',
        () async {
          stubCourseActivitiesGet(
            ApiResponse.error(statusCode: status, message: null),
          );
          final result = await moodleService.getUserCourseActivities();
          expect(result.ok, isFalse);
          expect(result.error, contains('Failed to fetch course activities'));
        },
      );
    }
    test('5. returns error when response is ok but data is null', () async {
      stubCourseActivitiesGet(
        ApiResponse.error(
          statusCode: 200,
          message: 'Failed to fetch course activities',
        ),
      );
      final result = await moodleService.getUserCourseActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch course activities'));
    });
    test('6. handles getIdToken exception', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failure'));
      final result = await moodleService.getUserCourseActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failure'));
    });
  });
  group('MoodleResult', () {
    test('1. ok returns true when error is null', () {
      final result = MoodleResult(data: 'test');
      expect(result.ok, isTrue);
    });

    test('2. ok returns false when error is not null', () {
      final result = MoodleResult(error: 'error');
      expect(result.ok, isFalse);
    });

    test('3. can be created with only data', () {
      final result = MoodleResult(data: 'data');
      expect(result.data, 'data');
      expect(result.error, isNull);
      expect(result.ok, isTrue);
    });

    test('4. can be created with only error', () {
      final result = MoodleResult(error: 'error');
      expect(result.data, isNull);
      expect(result.error, 'error');
      expect(result.ok, isFalse);
    });

    test('5. handles both data and error (though unusual)', () {
      final result = MoodleResult(data: 'data', error: 'error');
      expect(result.data, 'data');
      expect(result.error, 'error');
      expect(result.ok, isFalse);
    });

    test('6. type inference works correctly', () {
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
