import 'package:dcu_groups/services/auth/auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class Profile extends StatefulWidget {
  const Profile({super.key, required this.name, required this.email});

  final String name;
  final String email;

  @override
  State<Profile> createState() => _ProfileState();

  static Future<void> show(
    BuildContext context, {
    required String name,
    required String email,
  }) async {
    await showDialog(
      context: context,
      barrierDismissible: true, // tap outside to close
      builder: (context) => Profile(name: name, email: email),
    );
  }
}

class _ProfileState extends State<Profile> {
  late TextEditingController nameController = TextEditingController(text: "");
  late TextEditingController emailController = TextEditingController(text: "");

  @override
  initState() {
    super.initState();
    nameController = TextEditingController(text: widget.name);
    emailController = TextEditingController(text: widget.email);
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Profile'),
      content: Container(
        child: ElevatedButton(
          onPressed: () async {
            Navigator.of(context).pop();
            GoRouter.of(context).push("/user/setup");
          },
          child: Text('User Settings'),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await Auth.signOut();
          },
          child: Text('Log Out'),
        ),
        ElevatedButton(
          onPressed: () async {
            Navigator.of(context).pop();
            await Auth.signIn();
          },
          child: Text('Login'),
        ),
      ],
    );
  }
}
