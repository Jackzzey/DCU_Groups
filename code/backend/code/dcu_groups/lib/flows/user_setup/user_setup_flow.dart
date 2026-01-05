import 'package:dcu_groups/flows/user_setup/steps/academic.dart';
import 'package:dcu_groups/flows/user_setup/steps/confirmation.dart';
import 'package:dcu_groups/flows/user_setup/steps/group_dynamic.dart';
import 'package:dcu_groups/flows/user_setup/steps/identity.dart';
import 'package:dcu_groups/flows/user_setup/steps/study.dart';
import 'package:dcu_groups/models/user.dart';
import 'package:flutter/material.dart';

class UserSetupFlow extends StatefulWidget {
  const UserSetupFlow({super.key});

  @override
  State<UserSetupFlow> createState() => _UserSetupFlowState();
}

class _UserSetupFlowState extends State<UserSetupFlow> {
  int step = 0;

  late User user;

  @override
  void initState() {
    super.initState();
    user = User(
      id: 'temp-id', // assign real ID later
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
          time: TimeRange(startHour: 8, endHour: 17),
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
    if (step < steps.length - 1) {
      setState(() => step++);
    } else {
      submit();
    }
  }

  void prevStep() {
    if (step > 0) setState(() => step--);
  }

  void submit() {
    // user setup
    // register user in DB
    // nav to dash
  }

  late final List<Widget> steps = [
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
