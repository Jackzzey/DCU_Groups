import 'dart:convert';
import 'package:dcu_groups/classes/auth.dart';
import 'package:dcu_groups/flows/user_setup/steps/barrel.dart';
import 'package:dcu_groups/models/user.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;

class UserSetupFlow extends StatefulWidget {
  const UserSetupFlow({super.key});

  @override
  State<UserSetupFlow> createState() => _UserSetupFlowState();
}

class _UserSetupFlowState extends State<UserSetupFlow> {
  int step = 0;
  late User user;

  static const String apiBaseUrl =
      'http://localhost:8000/api';

  @override
  void initState() {
    super.initState();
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

  void nextStep() {
    if (step < steps.length - 1) setState(() => step++);
  }

  void prevStep() {
    if (step > 0) setState(() => step--);
  }

  Future<User> fetchOrCreateUser(fb.User firebaseUser) async {
    if (firebaseUser.uid.isEmpty) {
      throw Exception('Firebase UID is empty');
    }

    final idToken = await firebaseUser.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final fetchUrl = Uri.parse('$apiBaseUrl/users/?uid=${firebaseUser.uid}');
    final fetchResponse = await http.get(fetchUrl, headers: headers);

    if (fetchResponse.statusCode == 200) {
      final data = json.decode(fetchResponse.body);

      if (data != null) {
        if (data is Map<String, dynamic>) return User.fromJson(data);
        if (data is List &&
            data.isNotEmpty &&
            data[0] is Map<String, dynamic>) {
          return User.fromJson(data[0]);
        }
      }
    }

    final newUser = User(
      firebaseUid: firebaseUser.uid,
      displayName: firebaseUser.displayName ?? '',
      age: 15,
      academic: AcademicProfile(degree: '', year: 1),
      study: StudyProfile(
        style: StudyStyle.solo,
        focus: 0.5,
        collaboration: 0.5,
        urgency: 0.5,
        availability: Availability(
          days: [],
          timeRange: TimeRange(startHour: 9, endHour: 17),
        ),
      ),
      groupDynamic: GroupRoleProfile(
        leadership: 0.5,
        collaboration: 0.5,
        creativity: 0.5,
        reliability: 0.5,
      ),
    );

    final createResponse = await http.post(
      Uri.parse('$apiBaseUrl/users/'),
      headers: headers,
      body: json.encode(newUser.toJson()),
    );

    if (createResponse.statusCode == 201) {
      final createdJson = json.decode(createResponse.body);
      return User.fromJson(
        createdJson is Map<String, dynamic> ? createdJson : createdJson[0],
      );
    }

    throw Exception(
      'Failed to fetch or create user: ${createResponse.statusCode} ${createResponse.body}',
    );
  }

  Future<User> updateUserOnServer(User user, fb.User firebaseUser) async {
    final idToken = await firebaseUser.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    final patchUrl = Uri.parse('$apiBaseUrl/users/me/');
    final patchResponse = await http.patch(
      patchUrl,
      headers: headers,
      body: json.encode(user.toJson()),
    );

    if (patchResponse.statusCode == 200) {
      final updatedJson = json.decode(patchResponse.body);
      return User.fromJson(
        updatedJson is Map<String, dynamic> ? updatedJson : updatedJson[0],
      );
    }

    throw Exception(
      'Failed to update user: ${patchResponse.statusCode} ${patchResponse.body}',
    );
  }

  Future<void> submit(BuildContext context) async {
    try {
      final fbUser = fb.FirebaseAuth.instance.currentUser;
      if (fbUser == null) throw Exception('No Firebase user');

      final serverUser = await updateUserOnServer(user, fbUser);
      debugPrint(serverUser.toString());

      GoRouter.of(context).go('/dashboard'); // don't allow the user back to setup after setup
    } catch (e) {
      debugPrint(e.toString());
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to save user: $e')));
    }
  }

  late final List<Widget> steps = [
    AuthStep(
      onGoogleSignIn: (BuildContext context) async {
        final fb.User? firebaseUser = await Auth.signIn();
        if (firebaseUser == null) return;

        try {
          user = await fetchOrCreateUser(firebaseUser);
          if (user.displayName.isNotEmpty) {
            GoRouter.of(context).go('/dashboard');
            return;
          }
        } catch (_) {
        }

        nextStep();
      },
    ),
    IdentityStep(user: user, onNext: nextStep),
    AcademicStep(user: user, onNext: nextStep),
    StudyStep(user: user, onNext: nextStep),
    GroupDynamicStep(user: user, onNext: nextStep),
    ConfirmationStep(user: user, onNext: submit),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: step > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: prevStep,
              )
            : null,
        title: const Text('User Setup'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            LinearProgressIndicator(value: (step + 1) / steps.length),
            const SizedBox(height: 24),
            Expanded(child: steps[step]),
          ],
        ),
      ),
    );
  }
}
