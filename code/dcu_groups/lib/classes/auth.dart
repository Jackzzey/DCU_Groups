import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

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

  static Stream<User?> get authStateChanges =>
      _authStateStream ?? _authInstance.authStateChanges();

  static Future<void> initialize() async {
    try {
      await _authInstance.setPersistence(Persistence.SESSION);
      await Future.delayed(const Duration(milliseconds: 100));

      final result = await _authInstance.getRedirectResult();
      if (result.user != null) {
        debugPrint('Redirect sign-in successful: ${result.user!.email}');
      }
    } catch (e) {
      debugPrint('Auth initialization error: $e');
    }
  }

  static Future<User?> signIn({bool? forceMethod}) async {
    final method = forceMethod ?? usePopup;

    try {
      if (!kIsWeb) {
        throw UnsupportedError('Google sign-in requires Flutter Web.');
      }

      if (method) {
        final result = await _authInstance.signInWithPopup(_provider);
        return result.user;
      } else {
        await _authInstance.signInWithRedirect(_provider);
        return null;
      }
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
}
