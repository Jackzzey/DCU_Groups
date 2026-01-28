import 'dart:convert';
import 'package:dcu_groups/classes/auth.dart';
import 'package:dcu_groups/flows/user_setup/steps/barrel.dart';
import 'package:dcu_groups/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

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

  late User user;
  bool _isLoading = false;
  static const String apiBaseUrl = 'http://localhost:8082/api';

  int get currentStepIndex {
    final index = _stepNames.indexOf(widget.currentStep);
    return index != -1 ? index : 0;
  }

  @override
  void initState() {
    super.initState();
    _initializeUser();
  }

  @override
  void didUpdateWidget(covariant UserSetupFlow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentStep != widget.currentStep) {
      setState(() {});
    }
  }

  void _initializeUser() {
    user = User(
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
  }

  void _navigateToStep(int index) {
    if (index >= 0 && index < _stepNames.length) {
      context.go('/user/setup/${_stepNames[index]}');
    }
  }

  void nextStep() => _navigateToStep(currentStepIndex + 1);
  void prevStep() => _navigateToStep(currentStepIndex - 1);

  Future<User> fetchOrCreateUser(fb.User firebaseUser) async {
    final idToken = await firebaseUser.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final response = await Server.instance.get<Map<String, dynamic>>(
      "/api/users/?uid=${firebaseUser.uid}",
      headers,
    );

    if (response.ok && response.data != null) {
      final data = response.data!;
      return User.fromJson(data);
    }

    user = User(
      firebaseUid: firebaseUser.uid,
      displayName: firebaseUser.displayName ?? '',
      age: user.age,
      academic: user.academic,
      study: user.study,
      groupDynamic: user.groupDynamic,
    );

    final createResponse = await Server.instance.post<Map<String, dynamic>>(
      "/api/users/",
      user.toJson(),
      headers: headers,
    );

    if (createResponse.ok && createResponse.data != null) {
      final createdJson = createResponse.data!;
      return User.fromJson(createdJson);
    }

    throw Exception(createResponse.message ?? 'Failed to fetch or create user');
  }

  Future<void> submit(BuildContext context) async {
    setState(() => _isLoading = true);
    try {
      final fbUser = fb.FirebaseAuth.instance.currentUser;
      if (fbUser == null) throw Exception('No Firebase user');

      final idToken = await fbUser.getIdToken();
      final patchResponse = await http.patch(
        Uri.parse('$apiBaseUrl/users/me/'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $idToken',
        },
        body: json.encode(user.toJson()),
      );

      if (patchResponse.statusCode == 200) {
        context.go('/dashboard');
      } else {
        throw Exception('Update failed');
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildStepWidget() {
    switch (widget.currentStep) {
      case 'auth':
        return AuthStep(
          onGoogleSignIn: (ctx) async {
            final fb.User? firebaseUser = await Auth.signIn();
            if (firebaseUser == null) return;
            try {
              final existingUser = await fetchOrCreateUser(firebaseUser);
              setState(() => user = existingUser);
              if (user.displayName.isNotEmpty) {
                context.go('/dashboard');
                return;
              }
            } catch (_) {}
            nextStep();
          },
        );
      case 'identity':
        return IdentityStep(user: user, onNext: nextStep);
      case 'academic':
        return AcademicStep(user: user, onNext: nextStep);
      case 'study':
        return StudyStep(user: user, onNext: nextStep);
      case 'group-dynamic':
        return GroupDynamicStep(user: user, onNext: nextStep);
      case 'confirmation':
        return ConfirmationStep(user: user, onNext: submit);
      default:
        return AuthStep(
          onGoogleSignIn: (ctx) async {
            nextStep();
          },
        );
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
