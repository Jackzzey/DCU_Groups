import 'package:cached_network_image/cached_network_image.dart';
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/db/models/models_user.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class Profile extends StatelessWidget {
  const Profile({
    super.key,
    required this.isLoggedIn,
    required this.displayName,
    this.email,
    this.photoUrl,
    this.user,
    this.onSignIn,
    this.onSignOut,
  });

  final bool isLoggedIn;
  final String displayName;
  final String? email;
  final String? photoUrl;
  final UserModel? user;
  final Future<void> Function()? onSignIn;
  final Future<void> Function()? onSignOut;

  static Future<void> show(BuildContext context) async {
    final serverUser = Auth.serverUser;
    final firebaseUser = Auth.user;
    final isLoggedIn = serverUser != null && firebaseUser != null;

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) => Profile(
        isLoggedIn: isLoggedIn,
        displayName:
            serverUser?.displayName ?? firebaseUser?.displayName ?? 'Guest',
        email: firebaseUser?.email,
        photoUrl: firebaseUser?.photoURL,
        user: serverUser,
        onSignIn: () => Auth.signIn(),
        onSignOut: () => Auth.signOut(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Dialog(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 600),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ProfileHeader(
                displayName: displayName,
                email: email,
                photoUrl: photoUrl,
                pronouns: user?.pronouns,
              ),
              if (isLoggedIn && user != null)
                _ProfileBody(user: user!)
              else if (!isLoggedIn)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                  child: Text(
                    'Sign in to access your profile',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              _ProfileActions(
                isLoggedIn: isLoggedIn,
                onSignIn: onSignIn,
                onSignOut: onSignOut,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.displayName,
    required this.email,
    required this.photoUrl,
    required this.pronouns,
  });

  final String displayName;
  final String? email;
  final String? photoUrl;
  final String? pronouns;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colorScheme.primary, colorScheme.tertiary],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
        child: Column(
          children: [
            _Avatar(displayName: displayName, photoUrl: photoUrl),
            const SizedBox(height: 14),
            Text(
              displayName,
              style: textTheme.headlineSmall?.copyWith(
                color: colorScheme.onPrimary,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.5,
              ),
              textAlign: TextAlign.center,
            ),
            if (email != null) ...[
              const SizedBox(height: 4),
              Text(
                email!,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onPrimary.withValues(alpha: 0.8),
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (pronouns != null && pronouns!.isNotEmpty) ...[
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.onPrimary.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  pronouns!,
                  style: textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimary.withValues(alpha: 0.9),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.displayName, required this.photoUrl});

  final String displayName;
  final String? photoUrl;

  String get _initials {
    final words = displayName.trim().split(' ').where((w) => w.isNotEmpty);
    return words
        .take(2)
        .map((w) => w[0].toUpperCase())
        .join()
        .padRight(1, '?');
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    Widget child;
    if (photoUrl != null) {
      child = CachedNetworkImage(
        imageUrl: photoUrl!,
        fit: BoxFit.cover,
        width: 80,
        height: 80,
        placeholder:
            (_, _) => _InitialsAvatar(
              initials: _initials,
              colorScheme: colorScheme,
            ),
        errorWidget:
            (_, _, _) => _InitialsAvatar(
              initials: _initials,
              colorScheme: colorScheme,
            ),
        imageBuilder:
            (context, provider) => CircleAvatar(
              radius: 40,
              backgroundImage: provider,
              backgroundColor: colorScheme.onPrimary.withValues(alpha: 0.2),
            ),
      );
    } else {
      child = _InitialsAvatar(initials: _initials, colorScheme: colorScheme);
    }

    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: colorScheme.onPrimary.withValues(alpha: 0.4),
          width: 3,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipOval(child: child),
    );
  }
}

class _InitialsAvatar extends StatelessWidget {
  const _InitialsAvatar({
    required this.initials,
    required this.colorScheme,
  });

  final String initials;
  final ColorScheme colorScheme;

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: 40,
      backgroundColor: colorScheme.onPrimary.withValues(alpha: 0.2),
      child: Text(
        initials,
        style: TextStyle(
          color: colorScheme.onPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 26,
        ),
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.user});

  final UserModel user;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final hasAcademic = user.degree != null || user.year != null;
    final hasBio = user.bio != null && user.bio!.isNotEmpty;
    final hasInterests = user.interests.isNotEmpty;
    final hasFriends = user.friends.isNotEmpty;

    if (!hasAcademic && !hasBio && !hasInterests && !hasFriends) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (hasBio) ...[
            Text(
              user.bio!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.7),
                fontStyle: FontStyle.italic,
                height: 1.4,
              ),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 12),
          ],
          if (hasAcademic || hasFriends) ...[
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(
                  alpha: 0.5,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  if (hasAcademic)
                    _InfoTile(
                      icon: Icons.school_rounded,
                      text: [
                        if (user.degree != null) user.degree!,
                        if (user.year != null) 'Year ${user.year}',
                      ].join(' · '),
                    ),
                  if (hasAcademic && hasFriends) const Divider(height: 1),
                  if (hasFriends)
                    _InfoTile(
                      icon: Icons.people_rounded,
                      text:
                          '${user.friends.length} ${user.friends.length == 1 ? 'friend' : 'friends'}',
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (hasInterests) ...[
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children:
                  user.interests.map((interest) {
                    return Chip(
                      label: Text(
                        interest.name,
                        style: TextStyle(
                          fontSize: 11,
                          color: colorScheme.onSecondaryContainer,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      backgroundColor: colorScheme.secondaryContainer,
                      padding: EdgeInsets.zero,
                      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    );
                  }).toList(),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            icon,
            size: 16,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurface.withValues(alpha: 0.85),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileActions extends StatelessWidget {
  const _ProfileActions({
    required this.isLoggedIn,
    required this.onSignIn,
    required this.onSignOut,
  });

  final bool isLoggedIn;
  final Future<void> Function()? onSignIn;
  final Future<void> Function()? onSignOut;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isLoggedIn) ...[
            FilledButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                GoRouter.of(context).push('/user/setup');
              },
              icon: const Icon(Icons.edit_rounded, size: 18),
              label: const Text('Edit Profile'),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await onSignOut?.call();
                    },
                    icon: Icon(
                      Icons.logout_rounded,
                      size: 16,
                      color: colorScheme.error,
                    ),
                    label: Text(
                      'Log Out',
                      style: TextStyle(color: colorScheme.error),
                    ),
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(
                        color: colorScheme.error.withValues(alpha: 0.5),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      Navigator.of(context).pop();
                      await onSignIn?.call();
                    },
                    icon: const Icon(Icons.switch_account_rounded, size: 16),
                    label: const Text('Switch Account'),
                  ),
                ),
              ],
            ),
          ] else ...[
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(context).pop();
                await onSignIn?.call();
              },
              icon: const Icon(Icons.login_rounded, size: 18),
              label: const Text('Login'),
            ),
          ],
        ],
      ),
    );
  }
}
