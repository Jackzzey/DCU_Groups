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
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [colorScheme.surface, colorScheme.surface],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 24, top: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preferences',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface.withAlpha(240),
                      shadows: [
                        Shadow(
                          color: Colors.black.withAlpha(30),
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Customize your experience',
                    style: TextStyle(
                      fontSize: 14,
                      color: colorScheme.onSurface.withAlpha(180),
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
                    trailing: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: colorScheme.primary.withAlpha(100),
                          width: 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: LinearGradient(
                                begin: Alignment.bottomLeft,
                                end: Alignment.topRight,
                                colors: [
                                  colorScheme.inversePrimary.withAlpha(30),
                                  colorScheme.inversePrimary.withAlpha(50),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            child: DropdownButton<int>(
                              value: _settings!.colorIndex,
                              underline: const SizedBox(),
                              dropdownColor: colorScheme.surface,
                              borderRadius: BorderRadius.circular(12),
                              icon: Icon(
                                Icons.arrow_drop_down,
                                color: colorScheme.onSurface.withAlpha(220),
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
                                          border: Border.all(
                                            color: Colors.white.withAlpha(50),
                                            width: 1,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        'Color ${i + 1}',
                                        style: TextStyle(
                                          color: colorScheme.onSurface,
                                        ),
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
                        ],
                      ),
                    ),
                  ),
                  Divider(height: 32, color: colorScheme.primary.withAlpha(80)),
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
                        activeThumbColor: colorScheme.primary,
                        activeTrackColor: colorScheme.inversePrimary.withAlpha(
                          100,
                        ),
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
                trailing: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: colorScheme.primary.withAlpha(100),
                      width: 1,
                    ),
                  ),
                  child: Stack(
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: LinearGradient(
                            begin: Alignment.bottomLeft,
                            end: Alignment.topRight,
                            colors: [
                              colorScheme.inversePrimary.withAlpha(30),
                              colorScheme.inversePrimary.withAlpha(50),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: DropdownButton<Languages>(
                          value: _settings!.language,
                          underline: const SizedBox(),
                          dropdownColor: colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          icon: Icon(
                            Icons.arrow_drop_down,
                            color: colorScheme.onSurface.withAlpha(220),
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
                    ],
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
                    activeThumbColor: colorScheme.primary,
                    activeTrackColor: colorScheme.inversePrimary.withAlpha(100),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),

            _buildActionButton(
              colorScheme,
              onPressed: () async {
                GoRouter.of(context).push("/user/setup");
              },
              icon: Icons.person_outline,
              label: 'User Settings',
              isPrimary: false,
            ),

            const SizedBox(height: 12),

            _buildActionButton(
              colorScheme,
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
              icon: Icons.save_outlined,
              label: 'Save Settings',
              isPrimary: true,
            ),

            const SizedBox(height: 24),
          ],
        ),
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
          color: colorScheme.onSurface.withAlpha(180),
          letterSpacing: 1.2,
        ),
      ),
    );
  }

  Widget _buildSettingCard(ColorScheme colorScheme, {required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.primary.withAlpha(100), width: 1),
      ),
      child: Stack(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: LinearGradient(
                begin: Alignment.bottomLeft,
                end: Alignment.topRight,
                colors: [
                  colorScheme.inversePrimary.withAlpha(100),
                  colorScheme.inversePrimary.withAlpha(200),
                ],
              ),
            ),
          ),
          Padding(padding: const EdgeInsets.all(16), child: child),
        ],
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
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.white.withAlpha(40), Colors.white.withAlpha(10)],
            ),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: Colors.white.withAlpha(50), width: 1),
          ),
          child: Icon(
            icon,
            color: colorScheme.onSurface.withAlpha(220),
            size: 24,
          ),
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
                  fontWeight: FontWeight.w700,
                  color: colorScheme.onSurface.withAlpha(240),
                  shadows: [
                    Shadow(
                      color: Colors.black.withAlpha(30),
                      blurRadius: 2,
                      offset: const Offset(0, 1),
                    ),
                  ],
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: colorScheme.onSurface.withAlpha(180),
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

  Widget _buildActionButton(
    ColorScheme colorScheme, {
    required VoidCallback onPressed,
    required IconData icon,
    required String label,
    required bool isPrimary,
  }) {
    final primaryDecoration = BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      gradient: LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [
          colorScheme.inversePrimary.withAlpha(100),
          colorScheme.inversePrimary.withAlpha(200),
        ],
      ),
      border: Border.all(color: colorScheme.primary.withAlpha(100), width: 1),
    );

    final secondaryDecoration = BoxDecoration(
      borderRadius: BorderRadius.circular(14),
      color: Colors.white.withAlpha(10),
      border: Border.all(color: colorScheme.primary.withAlpha(100), width: 1),
    );

    return Container(
      decoration: isPrimary ? primaryDecoration : secondaryDecoration,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  color: colorScheme.onSurface.withAlpha(220),
                  size: 22,
                ),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface.withAlpha(240),
                    shadows: [
                      Shadow(
                        color: Colors.black.withAlpha(30),
                        blurRadius: 2,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}