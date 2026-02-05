import 'package:dcu_groups/services/auth.dart';
import 'package:dcu_groups/flows/user_setup/steps/barrel.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'dart:developer' as dev;

class UserSetupFlow extends StatefulWidget {
  final String currentStep;
  const UserSetupFlow({super.key, required this.currentStep});

  @override
  State<UserSetupFlow> createState() => _UserSetupFlowState();
}

class _UserSetupFlowState extends State<UserSetupFlow> {
  static const List<String> _stepNames = [
    'auth',
    'identity',
    'academic',
    'study',
    'group-dynamic',
    'confirmation',
  ];
  UserNotifier get userNotifier => Auth.serverUserNotifier;
  bool _isLoading = false;
  bool _isUserReady = false;

  int get currentStepIndex {
    final index = _stepNames.indexOf(widget.currentStep);
    return index != -1 ? index : 0;
  }

  @override
  void initState() {
    super.initState();
    _ensureUserInitialized();
  }

  void _ensureUserInitialized() {
    if (Auth.serverUserNotifier.user != null) {
      _isUserReady = true;
      return;
    }

    final initialUser = User(
      firebaseUid: 'temp-id',
      displayName: '',
      age: 15,
      academic: AcademicProfile(degree: '', year: 1),
      study: StudyProfile(
        style: StudyStyle.solo,
        focus: 0.5,
        collaboration: 0.5,
        urgency: 0.5,
        availability: Availability(
          days: [],
          timeRange: TimeRange(startHour: 8, endHour: 17),
        ),
      ),
      groupDynamic: GroupRoleProfile(
        leadership: 0.5,
        collaboration: 0.5,
        creativity: 0.5,
        reliability: 0.5,
      ),
    );

    Auth.serverUserNotifier.setUser(initialUser);
    _isUserReady = true;
  }

  void _navigateToStep(int index) {
    if (index >= 0 && index < _stepNames.length) {
      context.go('/user/setup/${_stepNames[index]}');
    }
  }

  void nextStep() {
    if (_isUserReady) {
      _navigateToStep(currentStepIndex + 1);
    }
  }

  void prevStep() => _navigateToStep(currentStepIndex - 1);

  Future<User> createOrPatchUser(fb.User firebaseUser) async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final current = userNotifier.user!;
    current.firebaseUid = firebaseUser.uid;

    final serverUser = await Auth.fetchServerUser(firebaseUser);
    if (serverUser != null) {
      dev.log(
        "Patching existing server user: ${current.firebaseUid}",
        name: 'UserSetup',
      );
      final response = await Server.instance.patch<Map<String, dynamic>>(
        "/api/users/me/",
        current.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok && response.data != null) {
        dev.log("Patch successful: ${response.data}", name: 'UserSetup');
        final updatedUser = User.fromJson(response.data!);
        userNotifier.setUser(updatedUser);
        return updatedUser;
      } else {
        throw Exception(response.message ?? "Failed to patch user");
      }
    } else {
      dev.log(
        "Creating new user with Firebase UID: ${firebaseUser.uid}",
        name: 'UserSetup',
      );
      final createResponse = await Server.instance.post<Map<String, dynamic>>(
        "/api/users/",
        current.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      if (createResponse.ok && createResponse.data != null) {
        final createdUser = User.fromJson(createResponse.data!);
        userNotifier.setUser(createdUser);
        return createdUser;
      } else {
        throw Exception(createResponse.message ?? "Failed to create user");
      }
    }
  }

  Future<void> submit(BuildContext context) async {
    final navigator = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    try {
      if (Auth.user == null) throw Exception('Not fb authenticated');
      await createOrPatchUser(Auth.user!);
      navigator.go("/dashboard");
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  _onGoogleSignIn() async {
    setState(() => _isLoading = true);
    try {
      await Auth.signIn();
      final serverUser = Auth.serverUser;
      if (serverUser != null) {
        userNotifier.setUser(serverUser);
      }
      if (mounted) {
        setState(() => _isUserReady = true);
        nextStep();
      }
    } catch (e) {
      debugPrint("Sign-in error: $e");
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildStepWidget() {
    switch (widget.currentStep) {
      case 'auth':
        return AuthStep(onGoogleSignIn: _onGoogleSignIn);
      case 'identity':
        return _isUserReady
            ? IdentityStep(userNotifier: userNotifier, onNext: nextStep)
            : const Center(child: CircularProgressIndicator());
      case 'academic':
        return _isUserReady
            ? AcademicStep(userNotifier: userNotifier, onNext: nextStep)
            : const Center(child: CircularProgressIndicator());
      case 'study':
        return _isUserReady
            ? StudyStep(userNotifier: userNotifier, onNext: nextStep)
            : const Center(child: CircularProgressIndicator());
      case 'group-dynamic':
        return _isUserReady
            ? GroupDynamicStep(userNotifier: userNotifier, onNext: nextStep)
            : const Center(child: CircularProgressIndicator());
      case 'confirmation':
        return _isUserReady
            ? ConfirmationStep(userNotifier: userNotifier, onNext: submit)
            : const Center(child: CircularProgressIndicator());
      default:
        return AuthStep(onGoogleSignIn: _onGoogleSignIn);
    }
  }

  @override
  Widget build(BuildContext context) {
    final index = currentStepIndex;

    return Scaffold(
      appBar: AppBar(
        leading: index > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: prevStep,
              )
            : null,
        title: const Text('User Details'),
      ),
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                LinearProgressIndicator(value: (index + 1) / _stepNames.length),
                const SizedBox(height: 24),
                Expanded(child: _buildStepWidget()),
              ],
            ),
          ),
          if (_isLoading) const Center(child: CircularProgressIndicator()),
        ],
      ),
    );
  }
}
