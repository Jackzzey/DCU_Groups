import 'package:dcu_groups/constants/languages.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/screens/settings/services/settings_storage.dart';
import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/main.dart';

class Settings {
  int colorIndex;
  Languages language;
  bool isAnonymous;

  Settings({
    required this.colorIndex,
    required this.language,
    required this.isAnonymous,
  });

  Color get color => themeColors[colorIndex];
  String get languageName => language.displayName;

  /// Load settings from storage
  static Future<Settings> load() async {
    final colorIndex = await SettingsStorage.loadColorIndex();
    final language = await SettingsStorage.loadLanguage();
    final anonymous = await SettingsStorage.loadAnonymous();

    return Settings(
      colorIndex: colorIndex,
      language: language,
      isAnonymous: anonymous,
    );
  }

  /// Save settings to storage
  Future<void> save() async {
    await SettingsStorage.save(
      colorIndex: colorIndex,
      language: language,
      anonymous: isAnonymous,
    );
  }

  /// Apply the theme immediately
  void applyTheme(BuildContext context) {
    DCUGroups.setTheme(
      context,
      ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: color,
          brightness: Brightness.dark,
        ),
      ),
    );
  }

  /// Reset to defaults
  static Future<Settings> reset() async {
    final defaultSettings = Settings(
      colorIndex: 0,
      language: Languages.english,
      isAnonymous: false,
    );
    await defaultSettings.save();
    return defaultSettings;
  }
}
