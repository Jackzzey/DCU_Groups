import 'package:dcu_groups/components/profile.dart';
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
      // leading: const Padding(
      //   padding: EdgeInsets.symmetric(horizontal: 8),
      //   child: Icon(Icons.group_work),
      // ),
      title: Text(title),
      actions: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12.0),
          child: IconButton(
            style: IconButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.onPrimary,
              shape: const CircleBorder(),
            ),
            icon: const Icon(Icons.person),
            tooltip: 'Profile',
            onPressed:
                onProfileTap ??
                () async {
                  await Profile.show(context, name: "", email: "");
                  // open/nav to profile
                },
          ),
        ),
      ],
    );
  }
}
