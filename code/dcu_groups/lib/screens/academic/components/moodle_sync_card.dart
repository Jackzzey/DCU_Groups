import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth/auth.dart';
import 'package:dcu_groups/services/moodle_integration/moodle_integration.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:web/web.dart' as web;

class MoodleSyncCard extends StatefulWidget {
  const MoodleSyncCard({super.key});

  @override
  State<MoodleSyncCard> createState() => _MoodleSyncCardState();
}

class _MoodleSyncCardState extends State<MoodleSyncCard> {
  bool _isLoading = false;
  bool _syncRequired = false;
  Map<String, dynamic>? _moodleData;

  @override
  void initState() {
    super.initState();
    _syncRequired = _userHasMoodleId();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkTicket();
    });
    Auth.serverUserNotifier.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    Auth.serverUserNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  bool _userHasMoodleId() {
    return Auth.serverUserNotifier.user?.academic.moodleId == null;
  }

  void _onUserChanged() {
    setState(() {
      _syncRequired = _userHasMoodleId();
    });
  }

  void _moodleRedirect() {
    final currentUrl = web.window.location.href;
    final uri = Uri.parse(
      '${BaseUrl.moodle.url}/local/redirector/local_redirector.php',
    ).replace(queryParameters: {'return': currentUrl});

    dev.log('Initiating Secure Redirect to: $uri', name: 'MoodleSync');
    web.window.location.assign(uri.toString());
  }

  void _checkTicket() {
    final uri = Uri.parse(web.window.location.href);
    String? ticket = uri.queryParameters['auth_ticket'];

    if (ticket == null && uri.fragment.contains('auth_ticket')) {
      final fragmentPart = uri.fragment.contains('?')
          ? uri.fragment.split('?').last
          : uri.fragment;
      ticket = Uri.splitQueryString(fragmentPart)['auth_ticket'];
    }

    if (ticket == null || ticket.isEmpty) return;
    final router = GoRouter.of(context);
    final state = GoRouterState.of(context);

    setState(() => _isLoading = true);

    _handleMoodleVerification(ticket).then((success) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final newQuery = Map<String, String>.from(state.uri.queryParameters)
        ..remove('auth_ticket');

      router.replace(state.uri.replace(queryParameters: newQuery).toString());
    });
  }

  Future<bool> _handleMoodleVerification(String ticket) async {
    final verifyResult = await MoodleIntegration.verifyTicket(ticket);
    if (verifyResult.ok && verifyResult.data != null) {
      _moodleData = verifyResult.data;
      final syncResult = await MoodleIntegration.syncUserWithMoodle(
        _moodleData!,
      );
      if (syncResult.ok) {
        dev.log(
          "Synced Server and Moodle User",
          name: "MoodleSyncCard:_handleMoodleVerification",
        );
      } else {
        dev.log(
          "Failed sync Server and Moodle User: ${verifyResult.error}",
          name: "MoodleSyncCard:_handleMoodleVerification",
        );
      }
      return true;
    }
    dev.log(
      "Failed to fetch or sync ticket: ${verifyResult.error}",
      name: "MoodleSyncCard:_handleMoodleVerification",
    );
    return false;
  }

  bool get _isSynced => _moodleData != null;
  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final height = constraints.maxHeight;
        final minDimension = width < height ? width : height;

        if (minDimension < 200) {
          return _buildCompactButton(context);
        }

        return FittedBox(
          fit: BoxFit.contain,
          child: SizedBox(
            width: 400,
            height: _moodleData != null ? 700 : 400,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(child: _buildSyncCard(context, width, height)),
                  if (_moodleData != null)
                    Flexible(child: _buildDataWidget(context, width, height)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompactButton(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color buttonColor;
    if (_syncRequired) {
      buttonColor = colors.error;
    } else if (_isSynced) {
      buttonColor = const Color(0xFF81C784);
    } else {
      buttonColor = colors.primary;
    }

    IconData iconData;
    if (_syncRequired) {
      iconData = Icons.warning_amber_rounded;
    } else if (_isSynced) {
      iconData = Icons.check_circle;
    } else {
      iconData = Icons.sync;
    }

    String text;
    if (_isLoading) {
      text = 'Syncing...';
    } else if (_syncRequired) {
      text = 'Sync Required';
    } else if (_isSynced) {
      text = 'Synced';
    } else {
      text = 'Sync';
    }

    return FittedBox(
      fit: BoxFit.contain,
      child: SizedBox(
        width: 120,
        height: 120,
        child: Card(
          color: buttonColor,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: _isLoading ? null : _moodleRedirect,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (_isLoading)
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        valueColor: AlwaysStoppedAnimation(colors.onPrimary),
                      ),
                    )
                  else
                    Icon(iconData, size: 48, color: colors.onPrimary),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colors.onPrimary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSyncCard(
    BuildContext context,
    double availableWidth,
    double availableHeight,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    Color iconColor;
    Color buttonColor;
    String title;
    String subtitle;

    if (_syncRequired) {
      iconColor = colors.error;
      buttonColor = colors.error;
      title = 'Sync Required';
      subtitle = 'Your Moodle ID is missing. Sync to continue.';
    } else if (_isSynced) {
      iconColor = const Color(0xFF81C784);
      buttonColor = const Color(0xFF81C784);
      title = 'Synced with Moodle';
      subtitle = 'Your degree, year, and courses are up to date';
    } else {
      iconColor = colors.primary.withAlpha(175);
      buttonColor = colors.primary;
      title = 'Quick Sync';
      subtitle =
          'Automatically import your degree, year, and courses from Moodle';
    }

    return Card(
      color: colors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.onSurface.withAlpha(30)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              _isLoading
                  ? Icons.sync
                  : iconColor == colors.error
                  ? Icons.warning_amber_rounded
                  : (_isSynced ? Icons.check_circle : Icons.sync),
              size: 64,
              color: _isLoading ? colors.primary : iconColor,
            ),
            const SizedBox(height: 24),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(
                width: 350,
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.onSurface.withAlpha(160),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _moodleRedirect,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : Icon(
                        _isSynced
                            ? Icons.refresh
                            : Icons.cloud_download_outlined,
                        color: colors.onPrimary,
                      ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _isLoading
                        ? 'Syncing...'
                        : (_isSynced
                              ? 'Re-sync with Moodle'
                              : (_syncRequired
                                    ? 'Sync Now'
                                    : 'Sync with Moodle')),
                    style: TextStyle(fontSize: 16, color: colors.onPrimary),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: buttonColor,
                  foregroundColor: colors.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  disabledBackgroundColor: buttonColor.withAlpha(100),
                  disabledForegroundColor: colors.onPrimary.withAlpha(150),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _isSynced
                    ? 'Re-syncing will update your data'
                    : _syncRequired
                    ? 'Moodle ID missing. Sync required.'
                    : 'This will overwrite any manually entered data',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurface.withAlpha(140),
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataWidget(
    BuildContext context,
    double availableWidth,
    double availableHeight,
  ) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final courses = _moodleData!['courses'] as List? ?? [];
    final user = _moodleData!['user']?['username'] ?? 'User';

    return Padding(
      padding: const EdgeInsets.only(top: 16.0),
      child: Card(
        color: colors.surfaceContainerHighest.withAlpha(40),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: colors.onSurface.withAlpha(20)),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Imported Data ($user)',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Divider(height: 24),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: courses.length,
                  itemBuilder: (context, index) {
                    final entry = courses[index];
                    final courseList = entry['course'] as List?;
                    final name = (courseList != null && courseList.isNotEmpty)
                        ? courseList[0]['fullname']
                        : 'Unknown Course';
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8.0),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                name,
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
