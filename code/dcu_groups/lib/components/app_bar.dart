import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/components/profile.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class CustomAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final VoidCallback? onProfileTap;
  const CustomAppBar({super.key, required this.title, this.onProfileTap});
  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      title: Text(title),
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: StreamBuilder<User?>(
            stream: Auth.authStateChanges,
            builder: (context, snapshot) {
              final user = snapshot.data;

              return IconButton(
                style: IconButton.styleFrom(
                  backgroundColor: user != null
                      ? Colors.green
                      : Theme.of(context).colorScheme.onPrimary,
                  shape: const CircleBorder(),
                ),
                icon: Icon(user != null ? Icons.person : Icons.login),
                tooltip: user != null
                    ? 'Profile: ${user.email}'
                    : 'Not signed in',
                onPressed: () async {
                  if (user != null) {
                    final fbUser = FirebaseAuth.instance.currentUser;
                    if (fbUser == null) throw Exception('No Firebase user');
                    final idToken = await fbUser.getIdToken();
                    final headers = {
                      'Content-Type': 'application/json',
                      'Authorization': 'Bearer $idToken',
                    };
                    debugPrint(
                      (await Server.instance.get("/api/users/me", headers:headers, base: BaseUrl.server)).toString(),
                    );
                    await Profile.show(
                      context,
                      name: user.displayName ?? '',
                      email: user.email ?? '',
                    );
                  } else {
                    await Auth.signInIfNeeded();
                  }
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
