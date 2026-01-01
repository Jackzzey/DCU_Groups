import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class Auth {
  Auth._();

  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final GoogleAuthProvider _provider = GoogleAuthProvider()
    ..addScope('email')
    ..addScope('profile')
    ..setCustomParameters({'prompt': 'select_account'});

  static bool usePopup = false;

  static User? get user => _auth.currentUser;

  static Stream<User?> get authStateChanges => _auth.authStateChanges();

  static Future<void> initialize() async {
    try {
      await _auth.setPersistence(Persistence.SESSION);
    await Future.delayed(Duration(milliseconds: 100));

      final result = await _auth.getRedirectResult();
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
        final result = await _auth.signInWithPopup(_provider);
        return result.user;
      } else {
        await _auth.signInWithRedirect(_provider);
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
      await _auth.signOut();
    } catch (e) {
      debugPrint('Sign-out error: $e');
    }
  }
}
