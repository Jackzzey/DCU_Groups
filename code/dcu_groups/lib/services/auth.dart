import 'dart:async';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:dcu_groups/services/db/models/user.dart' as user_model;
import 'dart:developer' as dev;

class Auth {
  Auth._();

  static final FirebaseAuth _authInstance = FirebaseAuth.instance;
  static Stream<User?>? _authStateStream;

  static final GoogleAuthProvider _provider = GoogleAuthProvider()
    ..addScope('email')
    ..addScope('profile')
    ..setCustomParameters({'prompt': 'select_account'});

  static bool usePopup = true;

  static User? get user => _authInstance.currentUser;

  static final UserNotifier serverUserNotifier = UserNotifier(null);
  static user_model.User? get serverUser => serverUserNotifier.user;
  static set serverUser(user_model.User? user) {
    if (user == null) return;
    serverUserNotifier.setUser(user);
  }

  static Stream<User?> get authStateChanges =>
      _authStateStream ?? _authInstance.userChanges();

  static Future<void> initialize() async {
    try {
      dev.log('Starting auth initialization', name: 'Auth');
      await _authInstance.setPersistence(Persistence.LOCAL);
      dev.log('Persistence set to LOCAL', name: 'Auth');
      await Future.delayed(const Duration(milliseconds: 100));
      final existingUser = _authInstance.currentUser;
      if (existingUser != null) {
        dev.log(
          'Recovered existing Firebase session',
          name: 'Auth',
          error: {'uid': existingUser.uid, 'email': existingUser.email},
        );
      } else {
        dev.log('No existing Firebase session found', name: 'Auth');
      }
      final result = await _authInstance.getRedirectResult();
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

  static Future<user_model.User?> fetchServerUser(User firebaseUser) async {
    try {
      final idToken = await getIdToken();
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $idToken',
      };

      final response = await Server.instance.get<Map<String, dynamic>>(
        "/api/users/me",
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        return user_model.User.fromJson(response.data!);
      }
    } catch (e) {
      debugPrint('Error fetching server user: $e');
    }

    return null;
  }

  static Future<User?> signIn({bool? forceMethod}) async {
    final method = forceMethod ?? usePopup;

    try {
      if (!kIsWeb) {
        throw UnsupportedError('Google sign-in requires Flutter Web.');
      }

      User? firebaseUser;

      if (method) {
        final result = await _authInstance.signInWithPopup(_provider);
        firebaseUser = result.user;
      } else {
        await _authInstance.signInWithRedirect(_provider);
        return null;
      }

      if (firebaseUser == null) return null;

      serverUser = await fetchServerUser(firebaseUser);

      return firebaseUser;
    } on FirebaseAuthException catch (e) {
      debugPrint('Sign-in error: ${e.code} - ${e.message}');

      if (method && e.code == 'auth/popup-blocked') {
        usePopup = false;
        return await signIn(forceMethod: false);
      }
      return null;
    }
  }

  static Future<User?> signInIfNeeded() async {
    if (user != null) return user;
    return await signIn();
  }

  static Future<void> signOut() async {
    try {
      await _authInstance.signOut();
    } catch (e) {
      debugPrint('Sign-out error: $e');
    }
  }

  static Future<String?> getIdToken() async {
    await signInIfNeeded();
    return user!.getIdToken();
  }
}
