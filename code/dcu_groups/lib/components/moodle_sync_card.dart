import 'package:dcu_groups/classes/auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;

class MoodleSyncCard extends StatefulWidget {
  const MoodleSyncCard({super.key});

  @override
  State<MoodleSyncCard> createState() => _MoodleSyncCardState();
}

class _MoodleSyncCardState extends State<MoodleSyncCard> {
  bool _isLoading = false;
  void _openMoodle() {
    final currentUrl = Uri.base.toString();
    final uri = Uri.parse(
      'http://revtrov-pc.tailcdc80.ts.net:8080/local/redirector/local_redirector.php',
    ).replace(queryParameters: {'return': currentUrl});
    launchUrl(
      uri,
      mode: LaunchMode.inAppWebView,
      webOnlyWindowName: '_self',
    );
  }

  Future<void> _syncWithMoodle() async {
    setState(() => _isLoading = true);
    final fb.User? firebaseUser = await Auth.signInIfNeeded();
    _openMoodle();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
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
                    : Icon(
                        Icons.cloud_download_outlined,
                        color: colors.onPrimary,
                      ),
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
    );
  }
}
