import 'package:dcu_groups/components/responsive_scaffold.dart';
import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/constants/languages.dart';
import 'package:dcu_groups/screens/interfaces/nav_screen.dart';
import 'package:dcu_groups/screens/settings/classes/settings.dart';
import 'package:dcu_groups/screens/types/screen_info.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SettingsScreen extends StatefulWidget implements NavScreen {
  const SettingsScreen({super.key});

  @override
  final String title = "Settings";

  static ScreenInfo get info => const ScreenInfo(
    routeName: '/settings',
    navLabel: 'Settings',
    navIcon: Icons.settings,
  );

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Settings? _settings;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    _settings = await Settings.load();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    if (_settings == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return ResponsiveScaffold(
      title: widget.title,
      showFab: false,
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            // Theme color
            ListTile(
              title: const Text('Theme Color'),
              trailing: DropdownButton<int>(
                value: _settings!.colorIndex,
                items: List.generate(
                  themeColors.length,
                  (i) => DropdownMenuItem(
                    value: i,
                    child: Container(
                      width: 24,
                      height: 24,
                      color: themeColors[i],
                    ),
                  ),
                ),
                onChanged: (i) {
                  if (i != null) setState(() => _settings!.colorIndex = i);
                },
              ),
            ),
            const SizedBox(height: 16),

            // Language
            ListTile(
              title: const Text('Language'),
              trailing: DropdownButton<Languages>(
                value: _settings!.language,
                items: Languages.values
                    .map(
                      (lang) => DropdownMenuItem(
                        value: lang,
                        child: Text(lang.displayName),
                      ),
                    )
                    .toList(),
                onChanged: (lang) {
                  if (lang != null) setState(() => _settings!.language = lang);
                },
              ),
            ),
            const SizedBox(height: 16),

            // Anonymous checkbox
            CheckboxListTile(
              title: const Text('Use anonymously'),
              value: _settings!.isAnonymous,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _settings!.isAnonymous = value);
                }
              },
            ),
            const SizedBox(height: 32),
            CheckboxListTile(
              title: const Text('Disable animations'),
              value: _settings!.animationsDisabled,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _settings!.animationsDisabled = value);
                  _settings!.applyDisableAnimations(context);
                }
              },
            ),
            ElevatedButton(
              onPressed: () async {
                GoRouter.of(context).push("/user/setup");
              },
              child: const Text('User Settings'),
            ),
            // Save button
            ElevatedButton(
              onPressed: () async {
                _settings!.applyTheme(context);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Settings saved!')),
                );
                await _settings!.save(); // put last
              },
              child: const Text('Save Settings'),
            ),
          ],
        ),
      ),
    );
  }
}
