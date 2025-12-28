import 'package:flutter/material.dart';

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
      title: Text('Edit Profile'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: InputDecoration(labelText: 'Name'),
            ),
            TextField(
              controller: emailController,
              decoration: InputDecoration(labelText: 'Email'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            // Save changes here
            print(
              'Name: ${nameController.text}, Email: ${emailController.text}',
            );
            Navigator.of(context).pop();
          },
          child: Text('Save'),
        ),
      ],
    );
    ;
  }
}
