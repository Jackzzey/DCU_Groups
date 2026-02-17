import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/mockito.dart';
import 'package:mockito/annotations.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:dcu_groups/services/server/response.dart';
import 'package:dcu_groups/services/db/models/models_user.dart' as user_model;

@GenerateNiceMocks([
  MockSpec<FirebaseAuth>(),
  MockSpec<User>(),
  MockSpec<UserCredential>(),
  MockSpec<Server>(),
  MockSpec<UserNotifier>(),
  MockSpec<PlatformInfo>(),
])
import 'auth_test.mocks.dart';
import 'auth_test_data.dart';

void main() {
  late MockFirebaseAuth mockAuth;
  late MockServer mockServer;
  late MockUser mockUser;
  late MockUserNotifier mockNotifier;
  late MockPlatformInfo mockPlatform;
  late AuthService authService;

  setUp(() {
    mockAuth = MockFirebaseAuth();
    mockServer = MockServer();
    mockUser = MockUser();
    mockNotifier = MockUserNotifier();
    mockPlatform = MockPlatformInfo();

    authService = AuthService(
      firebaseAuth: mockAuth,
      server: mockServer,
      platform: mockPlatform,
      serverUserNotifier: mockNotifier,
    );

    when(mockUser.uid).thenReturn('test-uid');
    when(mockUser.getIdToken()).thenAnswer((_) async => 'fake-token');
    when(mockAuth.currentUser).thenReturn(mockUser);
  });

  group('Session Initialization', () {
    test('1. recovers session and updates notifier on startup', () async {
      when(mockPlatform.isWeb).thenReturn(true);
      when(mockAuth.currentUser).thenReturn(mockUser);
      when(mockAuth.setPersistence(any)).thenAnswer((_) async => {});
      final mockCred = MockUserCredential();
      when(mockAuth.getRedirectResult()).thenAnswer((_) async => mockCred);
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.success(mockUserJson('test-uid')));
      await authService.initialize();
      verify(mockAuth.setPersistence(Persistence.LOCAL)).called(1);
      verify(
        mockNotifier.setUser(argThat(isA<user_model.UserModel>())),
      ).called(1);
    });
  });

  group('fetchServerUser', () {
    test('1. uses provided token and returns UserModel', () async {
      when(
        mockServer.get<Map<String, dynamic>>(
          '/api/users/me/',
          headers: argThat(
            containsPair('Authorization', 'Bearer passed-token'),
            named: 'headers',
          ),
          base: BaseUrl.server,
        ),
      ).thenAnswer((_) async => ApiResponse.success(mockUserJson('test-uid')));

      final result = await authService.fetchServerUser(
        mockUser,
        token: 'passed-token',
      );
      expect(result?.firebaseUid, 'test-uid');
      verifyNever(mockAuth.currentUser);
    });

    test('2. returns null and catches errors gracefully', () async {
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenThrow(Exception('Network Fail'));
      final result = await authService.fetchServerUser(
        mockUser,
        token: 'token',
      );
      expect(result, isNull);
    });
  });

  group('Web Sign-In Logic', () {
    test('1. signInWithPopup succeeds when platform is web', () async {
      when(mockPlatform.isWeb).thenReturn(true);
      final mockCred = MockUserCredential();
      when(mockCred.user).thenReturn(mockUser);
      when(mockAuth.signInWithPopup(any)).thenAnswer((_) async => mockCred);
      when(
        mockServer.get<Map<String, dynamic>>(
          any,
          headers: anyNamed('headers'),
          base: anyNamed('base'),
        ),
      ).thenAnswer((_) async => ApiResponse.success(mockUserJson('test-uid')));
      final user = await authService.signIn();
      expect(user?.uid, 'test-uid');
      verify(mockAuth.signInWithPopup(any)).called(1);
    });

    test('2. throws UnsupportedError when platform is not web', () async {
      when(mockPlatform.isWeb).thenReturn(false);
      expect(authService.signIn(), throwsA(isA<UnsupportedError>()));
    });

    test('3. switches to redirect if popup is blocked', () async {
      when(mockPlatform.isWeb).thenReturn(true);
      when(
        mockAuth.signInWithPopup(any),
      ).thenThrow(FirebaseAuthException(code: 'auth/popup-blocked'));
      when(mockAuth.signInWithRedirect(any)).thenAnswer((_) async => {});
      await authService.signIn(forceMethod: true);
      expect(authService.usePopup, isFalse);
      verify(mockAuth.signInWithRedirect(any)).called(1);
    });
  });

  group('Sign Out', () {
    test('1. clears both firebase and server user state', () async {
      await authService.signOut();
      verify(mockAuth.signOut()).called(1);
      verify(mockNotifier.clearUser()).called(1);
    });
  });
}
