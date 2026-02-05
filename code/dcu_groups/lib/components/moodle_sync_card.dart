import 'dart:developer' as dev;
import 'package:dcu_groups/services/auth.dart';
import 'package:dcu_groups/flows/user_setup/user_notifier.dart';
import 'package:dcu_groups/services/db/models/user.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:web/web.dart' as web;

class MoodleSyncCard extends StatefulWidget {
  const MoodleSyncCard({super.key});

  UserNotifier get userNotifier => Auth.serverUserNotifier;
  @override
  State<MoodleSyncCard> createState() => _MoodleSyncCardState();
}

class _MoodleSyncCardState extends State<MoodleSyncCard> {
  bool _isLoading = false;
  Map<String, dynamic>? _moodleData;

  @override
  void initState() {
    super.initState();
    _checkInitialSync();
    widget.userNotifier.addListener(_onUserChanged);
  }

  @override
  void dispose() {
    widget.userNotifier.removeListener(_onUserChanged);
    super.dispose();
  }

  void _onUserChanged() {
    setState(() {});
  }

  void _checkInitialSync() {
    final String fullHref = web.window.location.href;
    final uri = Uri.parse(fullHref);
    String? ticket;

    if (uri.queryParameters.containsKey('auth_ticket')) {
      ticket = uri.queryParameters['auth_ticket'];
    } else if (uri.fragment.contains('auth_ticket')) {
      final fragmentPart = uri.fragment.contains('?')
          ? uri.fragment.split('?').last
          : uri.fragment;
      ticket = Uri.splitQueryString(fragmentPart)['auth_ticket'];
    }

    if (ticket != null && ticket.isNotEmpty) {
      _verifyTicket(ticket).then((_) {
        if (!mounted) return;

        final GoRouter router = GoRouter.of(context);
        final GoRouterState state = GoRouterState.of(context);

        final newParams = Map<String, String>.from(state.uri.queryParameters)
          ..remove('auth_ticket');

        router.replace(
          state.uri.replace(queryParameters: newParams).toString(),
        );
      });
    }
  }

  Future<void> _serverSync() async {
    final idToken = await Auth.getIdToken();
    final headers = {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $idToken',
    };

    dev.log(
      'Auth.serverUser (cached): ${Auth.serverUser}',
      name: 'UserSetup:Auth',
    );

    User? serverUser = await Auth.fetchServerUser(Auth.user!);
    dev.log(
      'Fetched serverUser from backend: $serverUser',
      name: 'UserSetup:Auth',
    );

    dev.log('_moodleData raw: $_moodleData', name: 'UserSetup:Moodle');

    if (serverUser != null) {
      final moodleIdDynamic = _moodleData?["user"]?["id"];
      int? moodleId;
      if (moodleIdDynamic != null) {
        if (moodleIdDynamic is int) {
          moodleId = moodleIdDynamic;
        } else if (moodleIdDynamic is num) {
          moodleId = moodleIdDynamic.toInt();
        } else {
          moodleId = int.tryParse(moodleIdDynamic.toString());
        }
      }

      dev.log('Resolved Moodle ID: $moodleId', name: 'UserSetup:Moodle');

      serverUser.academic = serverUser.academic.copyWith(moodleId: moodleId);

      dev.log(
        "Patching server user with Moodle ID: $moodleId, Firebase UID: ${serverUser.firebaseUid}",
        name: 'UserSetup:Patch',
      );

      final response = await Server.instance.patch<Map<String, dynamic>>(
        "/api/users/me/",
        serverUser.toJson(),
        headers: headers,
        base: BaseUrl.server,
      );

      if (response.ok) {
        final data = response.data;
        if (data != null) {
          dev.log(
            "Patch successful. Server returned: $data",
            name: 'UserSetup:Patch',
          );
          widget.userNotifier.update(academic: serverUser.academic);
        } else {
          dev.log(
            "Patch failed: server returned null data",
            name: 'UserSetup:Patch',
            level: 1000,
          );
          throw Exception("Server returned empty data on patch");
        }
      } else {
        dev.log(
          "Patch failed: ${response.message}",
          name: 'UserSetup:Patch',
          level: 1000,
        );
        throw Exception(response.message ?? "Failed to patch user");
      }
    } else {
      dev.log(
        "No serverUser found to patch",
        name: 'UserSetup:Auth',
        level: 900,
      );
    }
  }

  Future<void> _verifyTicket(String ticket) async {
    setState(() => _isLoading = true);
    dev.log('Exchanging ticket for session...', name: 'MoodleSync');

    try {
      final response = await Server.instance.get<dynamic>(
        '/local/redirector/api.php?ticket=$ticket',
        base: BaseUrl.moodle,
      );

      if (response.ok &&
          response.data != null &&
          response.data is Map<String, dynamic>) {
        dev.log('Ticket verified. Session established.', name: 'MoodleSync');
        setState(() {
          _moodleData = response.data as Map<String, dynamic>;
        });
        await _serverSync();
      } else {
        dev.log(
          'Ticket exchange failed: ${response.message ?? 'No data received'}',
          name: 'MoodleSync',
        );
      }
    } catch (e) {
      dev.log('Error verifying ticket: $e', name: 'MoodleSync');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  bool get _isSynced => _moodleData != null;

  void _moodleRedirect() {
    final currentUrl = web.window.location.href;
    final uri = Uri.parse(
      '${BaseUrl.moodle.url}/local/redirector/local_redirector.php',
    ).replace(queryParameters: {'return': currentUrl});

    dev.log('Initiating Secure Redirect to: $uri', name: 'MoodleSync');
    web.window.location.assign(uri.toString());
  }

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

    final syncedColor = const Color(0xFF81C784);
    final buttonColor = _isSynced ? syncedColor : colors.primary;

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
                    Icon(
                      _isSynced ? Icons.check_circle : Icons.sync,
                      size: 48,
                      color: colors.onPrimary,
                    ),
                  const SizedBox(height: 8),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _isLoading
                          ? 'Syncing...'
                          : (_isSynced ? 'Synced' : 'Sync'),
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

    // Muted light green color for synced state
    final syncedColor = const Color(0xFF81C784);
    final buttonColor = _isSynced ? syncedColor : colors.primary;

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
              _isSynced ? Icons.check_circle : Icons.sync,
              size: 64,
              color: _isSynced ? syncedColor : colors.primary.withAlpha(175),
            ),
            const SizedBox(height: 24),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                _isSynced ? 'Synced with Moodle' : 'Quick Sync',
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
                  _isSynced
                      ? 'Your degree, year, and courses are up to date'
                      : 'Automatically import your degree, year, and courses from Moodle',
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
                              : 'Sync with Moodle'),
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
