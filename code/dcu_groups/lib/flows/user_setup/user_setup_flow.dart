import 'package:dcu_groups/classes/auth.dart';
import 'package:dcu_groups/flows/user_setup/steps/barrel.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/models/user.dart';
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

  late UserNotifier userNotifier;
  bool _isLoading = false;
  bool _isUserReady = false;

  int get currentStepIndex {
    final index = _stepNames.indexOf(widget.currentStep);
    return index != -1 ? index : 0;
  }

  @override
  void initState() {
    super.initState();
    _initializeUser();
    _loadServerUserIfAuthenticated();
  }

  void _initializeUser() {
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
    userNotifier = UserNotifier(initialUser);
  }

  Future<void> _loadServerUserIfAuthenticated() async {
    if (Auth.user != null && Auth.serverUser != null) {
      setState(() => _isLoading = true);
      userNotifier.user = Auth.serverUser!;
      setState(() {
        _isLoading = false;
        _isUserReady = true;
      });
    } else {
      setState(() => _isUserReady = true);
    }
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

    if (Auth.serverUser != null) {
      dev.log(
        "Patching existing server user: ${userNotifier.user.firebaseUid}",
        name: 'UserSetup',
      );
      final response = await Server.instance.patch<Map<String, dynamic>>(
        "/api/users/me/",
        userNotifier.user.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      dev.log(
        "Patch response: ok=${response.ok}, message=${response.message}",
        name: 'UserSetup',
      );

      if (response.ok) {
        final data = response.data;
        if (data != null) {
          dev.log("Patch successful, user data: $data", name: 'UserSetup');
          return User.fromJson(data);
        } else {
          dev.log(
            "Patch failed: server returned null data",
            name: 'UserSetup',
            level: 1000,
          );
          throw Exception("Server returned empty data on patch");
        }
      } else {
        dev.log(
          "Patch failed: ${response.message}",
          name: 'UserSetup',
          level: 1000,
        );
        throw Exception(response.message ?? "Failed to patch user");
      }
    } else {
      final current = userNotifier.user;
      current.firebaseUid = firebaseUser.uid;
      dev.log(
        "Creating new user with Firebase UID: ${firebaseUser.uid}",
        name: 'UserSetup',
      );
      dev.log("User payload: ${current.toJson()}", name: 'UserSetup');

      final createResponse = await Server.instance.post<Map<String, dynamic>>(
        "/api/users/",
        current.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      dev.log(
        "Create response: ok=${createResponse.ok}, message=${createResponse.message}",
        name: 'UserSetup',
      );

      if (createResponse.ok) {
        final data = createResponse.data;
        if (data != null) {
          dev.log("User creation successful, data: $data", name: 'UserSetup');
          return User.fromJson(data);
        } else {
          dev.log(
            "User creation failed: server returned null data",
            name: 'UserSetup',
            level: 1000,
          );
          throw Exception("Server returned empty data on creation");
        }
      } else {
        dev.log(
          "User creation failed: ${createResponse.message}",
          name: 'UserSetup',
          level: 1000,
        );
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
        userNotifier.user = serverUser;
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
        title: const Text('User Setup'),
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
