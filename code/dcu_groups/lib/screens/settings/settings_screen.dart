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
    try {
      _settings = await Settings.load();
    } catch (_) {
      _settings = Settings(
        colorIndex: 0,
        language: Languages.english,
        isAnonymous: false,
        animationsDisabled: false,
      );
    }
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_settings == null) {
      return Center(
        child: CircularProgressIndicator(
          valueColor: AlwaysStoppedAnimation<Color>(colorScheme.primary),
        ),
      );
    }

    return ResponsiveScaffold(
      title: widget.title,
      showFab: false,
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 24, top: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preferences',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Customize your experience',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),

          _buildSectionHeader('Appearance', colorScheme),
          _buildSettingCard(
            colorScheme,
            child: Column(
              children: [
                _buildSettingRow(
                  colorScheme,
                  icon: Icons.palette_outlined,
                  title: 'Theme Color',
                  trailing: _buildDropdownContainer(
                    colorScheme,
                    child: DropdownButton<int>(
                      value: _settings!.colorIndex,
                      underline: const SizedBox(),
                      dropdownColor: colorScheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(12),
                      icon: Icon(
                        Icons.arrow_drop_down,
                        color: colorScheme.onSurface,
                      ),
                      items: List.generate(
                        themeColors.length,
                        (i) => DropdownMenuItem(
                          value: i,
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: themeColors[i],
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Color ${i + 1}',
                                style: TextStyle(color: colorScheme.onSurface),
                              ),
                            ],
                          ),
                        ),
                      ),
                      onChanged: (i) {
                        if (i != null) {
                          setState(() => _settings!.colorIndex = i);
                        }
                      },
                    ),
                  ),
                ),
                Divider(height: 32, color: colorScheme.outlineVariant),
                _buildSettingRow(
                  colorScheme,
                  icon: Icons.animation_outlined,
                  title: 'Disable Animations',
                  subtitle: 'Reduce motion for better performance',
                  trailing: Transform.scale(
                    scale: 0.9,
                    child: Switch(
                      value: _settings!.animationsDisabled,
                      onChanged: (value) {
                        setState(() => _settings!.animationsDisabled = value);
                        _settings!.applyDisableAnimations(context);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionHeader('Language & Region', colorScheme),
          _buildSettingCard(
            colorScheme,
            child: _buildSettingRow(
              colorScheme,
              icon: Icons.language_outlined,
              title: 'Language',
              trailing: _buildDropdownContainer(
                colorScheme,
                child: DropdownButton<Languages>(
                  value: _settings!.language,
                  underline: const SizedBox(),
                  dropdownColor: colorScheme.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(12),
                  icon: Icon(
                    Icons.arrow_drop_down,
                    color: colorScheme.onSurface,
                  ),
                  items: Languages.values
                      .map(
                        (lang) => DropdownMenuItem(
                          value: lang,
                          child: Text(
                            lang.displayName,
                            style: TextStyle(color: colorScheme.onSurface),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (lang) {
                    if (lang != null) {
                      setState(() => _settings!.language = lang);
                    }
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 24),

          _buildSectionHeader('Privacy', colorScheme),
          _buildSettingCard(
            colorScheme,
            child: _buildSettingRow(
              colorScheme,
              icon: Icons.visibility_off_outlined,
              title: 'Use Anonymously',
              subtitle: 'Hide your identity from other users',
              trailing: Transform.scale(
                scale: 0.9,
                child: Switch(
                  value: _settings!.isAnonymous,
                  onChanged: (value) {
                    setState(() => _settings!.isAnonymous = value);
                  },
                ),
              ),
            ),
          ),

          const SizedBox(height: 32),

          SizedBox(
            height: 52,
            child: OutlinedButton.icon(
              onPressed: () async {
                GoRouter.of(context).push("/user/setup");
              },
              icon: const Icon(Icons.person_outline, size: 20),
              label: const Text(
                'User Settings',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            height: 52,
            child: FilledButton.icon(
              onPressed: () async {
                _settings!.applyTheme(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Row(
                      children: [
                        Icon(Icons.check_circle, color: colorScheme.onPrimary),
                        const SizedBox(width: 12),
                        const Text('Settings saved successfully!'),
                      ],
                    ),
                    backgroundColor: colorScheme.primary,
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                );
                await _settings!.save();
              },
              icon: const Icon(Icons.save_outlined, size: 20),
              label: const Text(
                'Save Settings',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
              ),
            ),
          ),

          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurfaceVariant,
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingCard(ColorScheme colorScheme, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant, width: 1),
      ),
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }

  Widget _buildDropdownContainer(ColorScheme colorScheme, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
        color: colorScheme.surfaceContainerHigh,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: child,
      ),
    );
  }

  Widget _buildSettingRow(
    ColorScheme colorScheme, {
    required IconData icon,
    required String title,
    String? subtitle,
    required Widget trailing,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: colorScheme.onPrimaryContainer, size: 24),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 12),
        trailing,
      ],
    );
  }
}
