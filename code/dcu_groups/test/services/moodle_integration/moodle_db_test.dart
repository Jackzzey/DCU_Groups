import 'dart:math';

import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_db.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';

@GenerateNiceMocks([MockSpec<Server>(), MockSpec<AuthService>()])
import 'moodle_db_test.mocks.dart';

String _rndStr(int len) => String.fromCharCodes(
  Iterable.generate(len, (_) => 97 + Random().nextInt(26)),
);
int _rndId() => Random().nextInt(9000) + 100;
const String _token = 'fake-db-token';

Map<String, dynamic> _course(int id) => {
  'id': id,
  'fullname': 'Course ${_rndStr(4)}',
  'shortname': '${_rndStr(3).toUpperCase()}-$id',
};

Map<String, dynamic> _assignment({int? courseId}) => {
  'id': _rndId(),
  'cmid': _rndId(),
  'course': courseId ?? _rndId(),
  'name': 'Assignment ${_rndStr(5)}',
  'duedate':
      DateTime.now().add(const Duration(days: 7)).millisecondsSinceEpoch ~/
      1000,
  'grade': 100,
};

Map<String, dynamic> _activity() => {
  ..._assignment(),
  'type': 'assign',
  'course_name': 'Course ${_rndStr(3)}',
};

void main() {
  late MockServer mockServer;
  late MockAuthService mockAuth;
  late MoodleDatabaseService service;

  setUp(() {
    mockServer = MockServer();
    mockAuth = MockAuthService();
    service = MoodleDatabaseService(server: mockServer, auth: mockAuth);
    when(mockAuth.getIdToken()).thenAnswer((_) async => _token);
  });

  tearDown(() {
    reset(mockServer);
    reset(mockAuth);
  });

  group('getUserCourse', () {
    void stub(int id, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/$id/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns course data on success', () async {
      final id = _rndId();
      final data = _course(id);
      stub(id, ApiResponse.success(data));
      final result = await service.getUserCourse(courseId: id);
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(id));
      verify(
        mockServer.get(
          '/api/users/me/courses/$id/',
          headers: argThat(
            containsPair('Authorization', 'Bearer $_token'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).called(1);
    });

    test('2. returns error on 404', () async {
      final id = _rndId();
      stub(id, ApiResponse.error(statusCode: 404, message: 'Not found'));
      final result = await service.getUserCourse(courseId: id);
      expect(result.ok, isFalse);
      expect(result.error, contains('Not found'));
    });

    test('3. returns error when data is null', () async {
      final id = _rndId();
      stub(id, ApiResponse.error(message: 'Failed to fetch course'));
      final result = await service.getUserCourse(courseId: id);
      expect(result.ok, isFalse);
    });

    test('4. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth error'));
      final result = await service.getUserCourse(courseId: _rndId());
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth error'));
    });

    test('5. returns error on network exception', () async {
      final id = _rndId();
      when(mockAuth.getIdToken()).thenAnswer((_) async => _token);
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Connection refused'));
      final result = await service.getUserCourse(courseId: id);
      expect(result.ok, isFalse);
      expect(result.error, contains('Connection refused'));
    });
  });

  group('getUserCourses', () {
    void stub(ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns list of courses on success', () async {
      final courses = [_course(_rndId()), _course(_rndId()), _course(_rndId())];
      stub(ApiResponse.success(courses));
      final result = await service.getUserCourses();
      expect(result.ok, isTrue);
      expect(result.data, isA<List>());
      expect(result.data, hasLength(3));
    });

    test('2. wraps single Map into a List', () async {
      final single = _course(_rndId());
      stub(ApiResponse.success(single));
      final result = await service.getUserCourses();
      expect(result.ok, isTrue);
      expect(result.data, hasLength(1));
      expect(result.data?.first['id'], equals(single['id']));
    });

    test('3. returns error for unexpected type (String)', () async {
      stub(ApiResponse.success('bad data'));
      final result = await service.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains('Expected list or object but received String'));
    });

    test('4. returns error when response is not ok', () async {
      stub(ApiResponse.error(message: 'Failed to fetch courses', statusCode: 500));
      final result = await service.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch courses'));
    });

    test('5. returns error when data is null', () async {
      stub(ApiResponse.error(message: 'Failed to fetch courses'));
      final result = await service.getUserCourses();
      expect(result.ok, isFalse);
    });

    test('6. returns error on network exception', () async {
      when(mockAuth.getIdToken()).thenAnswer((_) async => _token);
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Server unreachable'));
      final result = await service.getUserCourses();
      expect(result.ok, isFalse);
      expect(result.error, contains('Server unreachable'));
    });
  });

  group('getUserCourseWithAssignments', () {
    void stub(int courseId, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/$courseId/assignments/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns course with assignments list on success', () async {
      final cId = _rndId();
      final data = {
        'id': cId,
        'fullname': 'Test Course',
        'assignments': [_assignment(courseId: cId), _assignment(courseId: cId)],
      };
      stub(cId, ApiResponse.success(data));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(cId));
      expect(result.data?['assignments'], hasLength(2));
    });

    test('2. returns empty assignments list when key is missing', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.success({'id': cId, 'fullname': 'No Assign'}));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isTrue);
      expect(result.data?['assignments'], isEmpty);
    });

    test('3. returns error on 404', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.error(statusCode: 404, message: 'Course not found'));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Course not found'));
    });

    test('4. returns error on 500', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.error(statusCode: 500, message: 'Server Error'));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Server Error'));
    });

    test('5. uses fallback message when error message is null', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.error(statusCode: 404, message: null));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch assignments'));
    });

    test('6. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Token fetch failed'));
      final result =
          await service.getUserCourseWithAssignments(courseId: _rndId());
      expect(result.ok, isFalse);
      expect(result.error, contains('Token fetch failed'));
    });

    test('7. returns error on network exception', () async {
      final cId = _rndId();
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Connection failed'));
      final result = await service.getUserCourseWithAssignments(courseId: cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Connection failed'));
    });
  });

  group('getUserCourseAssignment', () {
    void stub(int cId, int aId, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/$cId/assignments/$aId/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns specific assignment on success', () async {
      final cId = _rndId();
      final aId = _rndId();
      final data = _assignment(courseId: cId)..['id'] = aId;
      stub(cId, aId, ApiResponse.success(data));
      final result =
          await service.getUserCourseAssignment(courseId: cId, assignmentId: aId);
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(aId));
    });

    test('2. returns error on 404', () async {
      final cId = _rndId();
      final aId = _rndId();
      stub(cId, aId, ApiResponse.error(statusCode: 404, message: 'Assignment not found'));
      final result =
          await service.getUserCourseAssignment(courseId: cId, assignmentId: aId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Assignment not found'));
    });

    test('3. uses fallback message when error message is null', () async {
      final cId = _rndId();
      final aId = _rndId();
      stub(cId, aId, ApiResponse.error(statusCode: 404, message: null));
      final result =
          await service.getUserCourseAssignment(courseId: cId, assignmentId: aId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch assignment'));
    });

    test('4. returns first item when server returns a list', () async {
      final cId = _rndId();
      final aId = _rndId();
      final item = _assignment(courseId: cId)..['id'] = aId;
      stub(cId, aId, ApiResponse.success([item]));
      final result =
          await service.getUserCourseAssignment(courseId: cId, assignmentId: aId);
      expect(result.ok, isTrue);
      expect(result.data?['id'], equals(aId));
    });

    test('5. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failed'));
      final result = await service.getUserCourseAssignment(
        courseId: _rndId(),
        assignmentId: _rndId(),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failed'));
    });

    test('6. returns error on network exception', () async {
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Connection lost'));
      final result = await service.getUserCourseAssignment(
        courseId: _rndId(),
        assignmentId: _rndId(),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Connection lost'));
    });
  });

  group('getUserActivities', () {
    void stub(ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/activities/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns list of activities on success', () async {
      final acts = [_activity(), _activity(), _activity()];
      stub(ApiResponse.success(acts));
      final result = await service.getUserActivities();
      expect(result.ok, isTrue);
      expect(result.data, hasLength(3));
    });

    test('2. wraps single Map into a List', () async {
      final single = _activity();
      stub(ApiResponse.success(single));
      final result = await service.getUserActivities();
      expect(result.ok, isTrue);
      expect(result.data, hasLength(1));
    });

    test('3. returns empty list for unexpected type', () async {
      stub(ApiResponse.success('unexpected'));
      final result = await service.getUserActivities();
      expect(result.ok, isTrue);
      expect(result.data, isEmpty);
    });

    test('4. returns error when response is not ok', () async {
      stub(ApiResponse.error(statusCode: 500, message: 'Failed to fetch activities'));
      final result = await service.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch activities'));
    });

    test('5. uses fallback message when error message is null', () async {
      stub(ApiResponse.error(statusCode: 404, message: null));
      final result = await service.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch activities'));
    });

    test('6. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failure'));
      final result = await service.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failure'));
    });

    test('7. returns error on network exception', () async {
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Network Timeout'));
      final result = await service.getUserActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Network Timeout'));
    });
  });

  group('getUserCourseActivities', () {
    void stub(ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/activities/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns list of activities on success', () async {
      final acts = [_activity(), _activity()];
      stub(ApiResponse.success(acts));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isTrue);
      expect(result.data, hasLength(2));
    });

    test('2. wraps single Map response into a List', () async {
      stub(ApiResponse.success(_activity()));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isTrue);
      expect(result.data, hasLength(1));
    });

    test('3. returns empty list for unexpected type (int)', () async {
      stub(ApiResponse.success(123));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isTrue);
      expect(result.data, isEmpty);
    });

    test('4. returns error when response is not ok', () async {
      stub(ApiResponse.error(statusCode: 500, message: 'Failed to fetch course activities'));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch course activities'));
    });

    test('5. uses fallback message when error message is null', () async {
      stub(ApiResponse.error(statusCode: 500, message: null));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to fetch course activities'));
    });

    test('6. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth Failure'));
      final result = await service.getUserCourseActivities();
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth Failure'));
    });
  });

  group('isTeacherForCourse', () {
    void stub(int courseId, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/$courseId/is_teacher/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns data when user is a teacher', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.success({'is_teacher': true, 'course_id': cId}));
      final result = await service.isTeacherForCourse(cId);
      expect(result.ok, isTrue);
      expect(result.data?['is_teacher'], isTrue);
    });

    test('2. returns data when user is not a teacher', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.success({'is_teacher': false}));
      final result = await service.isTeacherForCourse(cId);
      expect(result.ok, isTrue);
      expect(result.data?['is_teacher'], isFalse);
    });

    test('3. returns error on 403 forbidden', () async {
      final cId = _rndId();
      stub(cId, ApiResponse.error(statusCode: 403, message: 'Forbidden'));
      final result = await service.isTeacherForCourse(cId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Forbidden'));
    });

    test('4. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth error'));
      final result = await service.isTeacherForCourse(_rndId());
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth error'));
    });
  });

  group('getAssignmentGroups', () {
    void stub(int cId, int aId, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/users/me/courses/$cId/assignments/$aId/groups/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns list from groups key in Map response', () async {
      final cId = _rndId();
      final aId = _rndId();
      stub(cId, aId, ApiResponse.success({
        'groups': [
          {'id': 1, 'name': 'G1'},
          {'id': 2, 'name': 'G2'},
        ],
      }, statusCode: 200));
      final result =
          await service.getAssignmentGroups(courseId: cId, assignmentId: aId);
      expect(result.ok, isTrue);
      expect(result.data, hasLength(2));
    });

    test('2. returns list directly when response is a List', () async {
      final cId = _rndId();
      final aId = _rndId();
      stub(cId, aId, ApiResponse.success([
        {'id': 1},
        {'id': 2},
        {'id': 3},
      ], statusCode: 200));
      final result =
          await service.getAssignmentGroups(courseId: cId, assignmentId: aId);
      expect(result.ok, isTrue);
      expect(result.data, hasLength(3));
    });

    test('3. returns error on 404 not found', () async {
      final cId = _rndId();
      final aId = _rndId();
      stub(cId, aId, ApiResponse.error(statusCode: 404, message: 'Assignment not found'));
      final result =
          await service.getAssignmentGroups(courseId: cId, assignmentId: aId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Assignment not found'));
    });

    test('4. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Auth error'));
      final result = await service.getAssignmentGroups(
        courseId: _rndId(),
        assignmentId: _rndId(),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Auth error'));
    });

    test('5. returns error on network exception', () async {
      when(
        mockServer.get(any, headers: anyNamed('headers'), base: anyNamed('base')),
      ).thenThrow(Exception('Network error'));
      final result = await service.getAssignmentGroups(
        courseId: _rndId(),
        assignmentId: _rndId(),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Network error'));
    });
  });

  group('getGroupingSettings', () {
    void stub(int aId, ApiResponse<dynamic> r) {
      when(
        mockServer.get(
          '/api/groupings/assignment/$aId/',
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => r);
    }

    test('1. returns settings map on success', () async {
      final aId = _rndId();
      final data = {'assignment_id': aId, 'group_size': 4};
      stub(aId, ApiResponse.success(data));
      final result = await service.getGroupingSettings(assignmentId: aId);
      expect(result.ok, isTrue);
      expect(result.data?['assignment_id'], equals(aId));
    });

    test('2. returns error when response is not ok', () async {
      final aId = _rndId();
      stub(aId, ApiResponse.error(message: 'Not found'));
      final result = await service.getGroupingSettings(assignmentId: aId);
      expect(result.ok, isFalse);
    });

    test('3. returns error when getIdToken throws', () async {
      when(mockAuth.getIdToken()).thenThrow(Exception('Token error'));
      final result = await service.getGroupingSettings(assignmentId: _rndId());
      expect(result.ok, isFalse);
      expect(result.error, contains('Token error'));
    });
  });

  group('saveGroupingSettings', () {
    test('1. returns saved settings on success', () async {
      final aId = _rndId();
      final settings = {'group_size': 5, 'algorithm': 'balanced'};
      when(
        mockServer.post(
          '/api/groupings/settings/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success({'id': _rndId(), ...settings}));

      final result = await service.saveGroupingSettings(
        assignmentId: aId,
        settings: settings,
      );
      expect(result.ok, isTrue);
      expect(result.data?['group_size'], equals(5));
    });

    test('2. includes groupingId and courseId in payload when provided',
        () async {
      final aId = _rndId();
      final gId = _rndId();
      final cId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/settings/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(<String, dynamic>{}));

      await service.saveGroupingSettings(
        assignmentId: aId,
        groupingId: gId,
        courseId: cId,
        settings: {'group_size': 3},
      );

      final captured = verify(
        mockServer.post(
          '/api/groupings/settings/',
          captureAny,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).captured.first as Map<String, dynamic>;

      expect(captured['grouping_id'], equals(gId));
      expect(captured['course_id'], equals(cId));
      expect(captured['assignment_id'], equals(aId));
    });

    test('3. returns error when server returns failure', () async {
      when(
        mockServer.post(
          any,
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.error(message: 'Save failed'));

      final result = await service.saveGroupingSettings(
        assignmentId: _rndId(),
        settings: {},
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Save failed'));
    });
  });

  group('pushGroupingToMoodle', () {
    test('1. returns data on success', () async {
      final gId = _rndId();
      final aId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/$gId/push-to-moodle/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success({'pushed': true, 'grouping_id': gId}),
      );

      final result = await service.pushGroupingToMoodle(
        groupingId: gId,
        assignmentId: aId,
      );
      expect(result.ok, isTrue);
      expect(result.data?['pushed'], isTrue);
    });

    test('2. includes optional groupingName in payload', () async {
      final gId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/$gId/push-to-moodle/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(<String, dynamic>{}));

      await service.pushGroupingToMoodle(
        groupingId: gId,
        assignmentId: _rndId(),
        groupingName: 'My Grouping',
      );

      final captured = verify(
        mockServer.post(
          '/api/groupings/$gId/push-to-moodle/',
          captureAny,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).captured.first as Map<String, dynamic>;
      expect(captured['grouping_name'], equals('My Grouping'));
    });

    test('3. returns error when server push fails', () async {
      final gId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/$gId/push-to-moodle/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(message: 'Failed to push grouping to Moodle'),
      );

      final result = await service.pushGroupingToMoodle(
        groupingId: gId,
        assignmentId: _rndId(),
      );
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to push grouping to Moodle'));
    });
  });

  group('autoAssignUserToGroup', () {
    test('1. returns assignment result on success', () async {
      final gId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/$gId/auto-assign/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success({'group_id': _rndId(), 'assigned': true}),
      );

      final result = await service.autoAssignUserToGroup(groupingId: gId);
      expect(result.ok, isTrue);
      expect(result.data?['assigned'], isTrue);
    });

    test('2. passes userId and algorithm in payload', () async {
      final gId = _rndId();
      const uid = 'user-uid-abc';
      when(
        mockServer.post(
          '/api/groupings/$gId/auto-assign/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(<String, dynamic>{}));

      await service.autoAssignUserToGroup(
        groupingId: gId,
        userId: uid,
        algorithm: 'balanced',
      );

      final captured = verify(
        mockServer.post(
          '/api/groupings/$gId/auto-assign/',
          captureAny,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).captured.first as Map<String, dynamic>;
      expect(captured['user_id'], equals(uid));
      expect(captured['algorithm'], equals('balanced'));
    });

    test('3. returns error when server returns failure', () async {
      final gId = _rndId();
      when(
        mockServer.post(
          '/api/groupings/$gId/auto-assign/',
          any,
          headers: anyNamed('headers'),
          base: BaseUrl.server,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(message: 'Failed to auto-assign to group'),
      );

      final result = await service.autoAssignUserToGroup(groupingId: gId);
      expect(result.ok, isFalse);
      expect(result.error, contains('Failed to auto-assign to group'));
    });
  });
}
