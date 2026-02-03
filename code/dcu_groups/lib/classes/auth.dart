import 'dart:async';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:dcu_groups/models/user.dart' as userModel;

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
  static userModel.User? get serverUser => serverUserNotifier.user;
  static set serverUser(userModel.User? user) {
    if (user == null) return;
    serverUserNotifier.setUser(user);
  }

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

  static Future<userModel.User?> fetchServerUser(User firebaseUser) async {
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
        return userModel.User.fromJson(response.data!);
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
