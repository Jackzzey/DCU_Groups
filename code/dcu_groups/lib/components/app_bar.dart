import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/components/profile.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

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
          child: ListenableBuilder(
            listenable: Auth.serverUserNotifier,
            builder: (context, _) {
              final serverUser = Auth.serverUser;

              if (serverUser == null || Auth.user == null) {
                return IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.onPrimary,
                    shape: const CircleBorder(),
                  ),
                  icon: const Icon(Icons.login),
                  tooltip: 'Not signed in',
                  onPressed: () async {
                    await Auth.signInIfNeeded();
                  },
                );
              }
              final photoUrl = Auth.user!.photoURL;
              final cachedProvider = photoUrl != null
                  ? CachedNetworkImage(
                      imageUrl: photoUrl,
                      placeholder: (context, url) =>
                          CircleAvatar(child: Icon(Icons.person)),
                      errorWidget: (context, url, error) =>
                          CircleAvatar(child: Icon(Icons.person)),
                      imageBuilder: (context, imageProvider) =>
                          CircleAvatar(backgroundImage: imageProvider),
                    )
                  : null;
              return Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(serverUser.displayName),
                  ),
                  IconButton(
                    padding: EdgeInsets.zero,
                    icon: CircleAvatar(
                      radius: 18,
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      child:
                          cachedProvider ??
                          Text(
                            serverUser.displayName.isNotEmpty
                                ? serverUser.displayName[0].toUpperCase()
                                : '?',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                    ),
                    tooltip: 'Profile: ${serverUser.displayName}',
                    onPressed: () async {
                      await Profile.show(
                        context,
                        name: serverUser.displayName,
                        email: Auth.user?.email ?? "None provided",
                      );
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
