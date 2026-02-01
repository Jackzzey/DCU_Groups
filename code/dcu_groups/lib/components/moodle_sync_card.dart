import 'dart:developer' as dev;
import 'package:dcu_groups/services/server/reponse.dart';
import 'package:dcu_groups/services/server/server.dart';
import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;

class MoodleSyncCard extends StatefulWidget {
  const MoodleSyncCard({super.key});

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
  }

  void _checkInitialSync() {
    final cookies = web.document.cookie;
    dev.log('Initial cookie check: $cookies', name: 'MoodleSync');
    
    if (cookies.contains('MoodleSession')) {
      dev.log('MoodleSession detected on load, attempting sync', name: 'MoodleSync');
      _syncWithMoodle();
    }
  }

  void _openMoodle() {
    final currentUrl = web.window.location.href;
    final uri = Uri.parse(
      '${BaseUrl.moodle.url}/local/redirector/local_redirector.php',
    ).replace(queryParameters: {'return': currentUrl});
    
    dev.log('Redirecting to: $uri', name: 'MoodleSync');
    web.window.open(uri.toString(), '_self');
  }

  Future<ApiResponse<void>> _syncWithMoodle() async {
    setState(() => _isLoading = true);
    dev.log('Sync process started', name: 'MoodleSync');

    try {
      final response = await Server.instance.get<dynamic>(
        '/local/redirector/api.php',
        base: BaseUrl.moodle,
      );

      if (response.ok && response.data != null) {
        _handleCourses(response.data);
        return ApiResponse.success(null, statusCode: 200);
      } 
      
      if (response.statusCode == 401) {
        dev.log('Unauthorized (401). Redirecting...', name: 'MoodleSync');
        if (_moodleData == null) _openMoodle();
        return ApiResponse.error(statusCode: 401, message: 'Login required');
      }

      dev.log('Sync failed: ${response.message}', name: 'MoodleSync');
      return ApiResponse.error(statusCode: response.statusCode, message: response.message);

    } catch (e) {
      dev.log('Critical failure during sync: $e', name: 'MoodleSync', error: e);
      return ApiResponse.error(message: e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
      dev.log('Sync process terminated', name: 'MoodleSync');
    }
  }

  void _handleCourses(dynamic data) {
    try {
      setState(() {
        _moodleData = data as Map<String, dynamic>;
      });
      
      final username = _moodleData!['user']?['username'] ?? 'Unknown';
      final courses = _moodleData!['courses'] as List? ?? [];
      dev.log('Stored data for $username. Courses: ${courses.length}', name: 'MoodleSync');
    } catch (e) {
      dev.log('Data processing error: $e', name: 'MoodleSync');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Card(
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
                Icon(Icons.sync, size: 64, color: colors.primary.withAlpha(175)),
                const SizedBox(height: 24),
                Text(
                  'Quick Sync',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Automatically import your degree, year, and courses from Moodle',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: colors.onSurface.withAlpha(160),
                  ),
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _isLoading ? null : _syncWithMoodle,
                    icon: _isLoading
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation(colors.onPrimary),
                            ),
                          )
                        : Icon(Icons.cloud_download_outlined, color: colors.onPrimary),
                    label: Text(
                      _isLoading ? 'Syncing...' : 'Sync with Moodle',
                      style: TextStyle(fontSize: 16, color: colors.onPrimary),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      disabledBackgroundColor: colors.primary.withAlpha(100),
                      disabledForegroundColor: colors.onPrimary.withAlpha(150),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'This will overwrite any manually entered data',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurface.withAlpha(140),
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_moodleData != null) _buildDataWidget(theme, colors),
      ],
    );
  }

  Widget _buildDataWidget(ThemeData theme, ColorScheme colors) {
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
            children: [
              Text(
                'Imported Data ($user)',
                style: theme.textTheme.labelLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const Divider(height: 24),
              ...courses.map((entry) {
                final courseList = entry['course'] as List?;
                final name = (courseList != null && courseList.isNotEmpty) 
                    ? courseList[0]['fullname'] 
                    : 'Unknown Course';
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
                  child: Row(
                    children: [
                      Icon(Icons.check_circle_outline, size: 16, color: colors.primary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: theme.textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}