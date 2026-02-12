import 'dart:async';
import 'package:dcu_groups/services/auth/user_notifier.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/user.dart' as user_model;
import 'dart:developer' as dev;

import 'package:go_router/go_router.dart';

class PlatformInfo {
  bool get isWeb => kIsWeb;
}

class AuthService {
  final PlatformInfo platform;
  final FirebaseAuth firebaseAuth;
  final Server server;
  final UserNotifier _serverUserNotifier;
  final GoogleAuthProvider _provider;
  bool _usePopup = true;

  AuthService({
    required this.firebaseAuth,
    required this.server,
    PlatformInfo? platform,
    UserNotifier? serverUserNotifier,
  }) : platform = platform ?? PlatformInfo(),
       _serverUserNotifier = serverUserNotifier ?? UserNotifier(null),
       _provider = GoogleAuthProvider()
         ..addScope('email')
         ..addScope('profile')
         ..setCustomParameters({'prompt': 'select_account'});

  User? get user => firebaseAuth.currentUser;

  user_model.UserModel? get serverUser => _serverUserNotifier.user;
  set serverUser(user_model.UserModel? user) {
    _serverUserNotifier.setUser(user);
  }

  UserNotifier get serverUserNotifier => _serverUserNotifier;

  bool get usePopup => _usePopup;
  set usePopup(bool value) => _usePopup = value;

  Stream<User?> get authStateChanges => firebaseAuth.userChanges();

  Future<void> initialize() async {
    try {
      dev.log('Starting auth initialization', name: 'Auth');
      await firebaseAuth.setPersistence(Persistence.LOCAL);
      dev.log('Persistence set to LOCAL', name: 'Auth');

      await Future.delayed(const Duration(milliseconds: 100));

      final existingUser = firebaseAuth.currentUser;
      if (existingUser != null) {
        dev.log(
          'Recovered existing Firebase session',
          name: 'Auth',
          error: {'uid': existingUser.uid, 'email': existingUser.email},
        );
      } else {
        dev.log('No existing Firebase session found', name: 'Auth');
      }

      final result = await firebaseAuth.getRedirectResult();
      if (result.user != null) {
        dev.log(
          'Redirect sign-in completed',
          name: 'Auth',
          error: {'uid': result.user!.uid, 'email': result.user!.email},
        );
        serverUser = await fetchServerUser(result.user!);
        dev.log('Server user fetched from redirect result', name: 'Auth');
        return;
      }

      if (existingUser != null) {
        dev.log('Using recovered session (no redirect result)', name: 'Auth');
        serverUser = await fetchServerUser(existingUser);
        dev.log('Server user fetched from recovered session', name: 'Auth');
        return;
      }

      dev.log('No redirect result and no recovered session', name: 'Auth');
    } catch (e, st) {
      dev.log(
        'Auth initialization failed',
        name: 'Auth',
        error: e,
        stackTrace: st,
      );
    }
  }

  Future<user_model.UserModel?> fetchServerUser(
    User firebaseUser, {
    String? token,
  }) async {
    try {
      final idToken = token ?? await getIdToken();
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      };

      final response = await server.get<Map<String, dynamic>>(
        "/api/users/me",
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return user_model.UserModel.fromJson(response.data!);
      } else {
        dev.log(
          'Server returned error or empty data',
          name: 'Auth.fetchServerUser',
          error: 'Status: ${response.statusCode}',
        );
      }
    } catch (e, st) {
      dev.log(
        'Error fetching server user',
        name: 'Auth.fetchServerUser',
        error: e,
        stackTrace: st,
      );
    }
    return null;
  }

  Future<User?> signIn({bool? forceMethod}) async {
    final method = forceMethod ?? _usePopup;

    try {
      if (!platform.isWeb) {
        throw UnsupportedError('Google sign-in requires Flutter Web.');
      }

      User? firebaseUser;
      if (method) {
        dev.log('Attempting sign-in with popup', name: 'Auth.signIn');
        final result = await firebaseAuth.signInWithPopup(_provider);
        firebaseUser = result.user;
      } else {
        dev.log('Attempting sign-in with redirect', name: 'Auth.signIn');
        await firebaseAuth.signInWithRedirect(_provider);
        return null;
      }

      if (firebaseUser == null) {
        dev.log('Sign-in completed but user is null', name: 'Auth.signIn');
        return null;
      }

      serverUser = await fetchServerUser(firebaseUser);
      return firebaseUser;
    } on FirebaseAuthException catch (e, st) {
      dev.log(
        'Firebase Auth error during sign-in',
        name: 'Auth.signIn',
        error: '${e.code}: ${e.message}',
        stackTrace: st,
      );

      if (method && e.code == 'auth/popup-blocked') {
        dev.log('Popup blocked, falling back to redirect', name: 'Auth.signIn');
        _usePopup = false;
        return await signIn(forceMethod: false);
      }
      return null;
    } catch (e, st) {
      dev.log(
        'Unexpected error during sign-in',
        name: 'Auth.signIn',
        error: e,
        stackTrace: st,
      );
      if (e is UnsupportedError) rethrow;
      return null;
    }
  }

  Future<User?> signInIfNeeded() async {
    if (user != null) return user;
    return await signIn();
  }

  Future<void> signOut() async {
    try {
      dev.log('Attempting sign-out', name: 'Auth.signOut');
      await firebaseAuth.signOut();
      serverUser = null;
      dev.log('Sign-out successful', name: 'Auth.signOut');
    } catch (e, st) {
      dev.log('Sign-out error', name: 'Auth.signOut', error: e, stackTrace: st);
    }
  }

  Future<String?> getIdToken() async {
    final currentUser = await signInIfNeeded();
    if (currentUser == null) {
      dev.log(
        'Could not get ID token: User is null after sign-in attempt',
        name: 'Auth.token',
      );
      return null;
    }
    return currentUser.getIdToken();
  }
}

class Auth {
  Auth._();
  static final AuthService _instance = AuthService(
    firebaseAuth: FirebaseAuth.instance,
    server: Server.instance,
    platform: PlatformInfo(),
  );

  static AuthService get instance => _instance;
  static User? get user => _instance.user;
  static UserNotifier get serverUserNotifier => _instance.serverUserNotifier;
  static user_model.UserModel? get serverUser => _instance.serverUser;
  static set serverUser(user_model.UserModel? user) {
    _instance.serverUser = user;
  }

  static Stream<User?>? _authStateStream;
  static final GoogleAuthProvider _provider = GoogleAuthProvider()
    ..addScope('email')
    ..addScope('profile')
    ..setCustomParameters({'prompt': 'select_account'});
  static bool usePopup = true;
  static Stream<User?> get authStateChanges =>
      _authStateStream ?? _instance.authStateChanges;
  static Future<void> initialize() async {
    _instance.usePopup = usePopup;
    await _instance.initialize();
    usePopup = _instance.usePopup;
  }

  static Future<user_model.UserModel?> fetchServerUser(
    User firebaseUser,
  ) async {
    return _instance.fetchServerUser(firebaseUser);
  }

  static Future<User?> signIn({bool? forceMethod}) async {
    _instance.usePopup = usePopup;
    final result = await _instance.signIn(forceMethod: forceMethod);
    usePopup = _instance.usePopup;
    return result;
  }

  static Future<User?> signInIfNeeded() async {
    _instance.usePopup = usePopup;
    final result = await _instance.signInIfNeeded();
    usePopup = _instance.usePopup;
    return result;
  }

  static Future<void> signOut() async {
    await _instance.signOut();
  }

  static Future<String?> getIdToken() async {
    return _instance.getIdToken();
  }
}
