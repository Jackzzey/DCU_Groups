import 'package:dcu_groups/constants/languages.dart';
import 'package:flutter/material.dart';
import 'package:dcu_groups/screens/settings/services/settings_storage.dart';
import 'package:dcu_groups/constants/colors.dart';
import 'package:dcu_groups/main.dart';

class Settings {
  int colorIndex;
  Languages language;
  bool isAnonymous;
  bool animationsDisabled;

  Settings({
    required this.colorIndex,
    required this.language,
    required this.isAnonymous,
    required this.animationsDisabled,
  });

  Color get color => themeColors[colorIndex];
  String get languageName => language.displayName;

  static Future<Settings> load() async {
    final colorIndex = await SettingsStorage.loadColorIndex();
    final language = await SettingsStorage.loadLanguage();
    final anonymous = await SettingsStorage.loadAnonymous();
    final animationsDisabled = await SettingsStorage.loadAnimationsDisabled();

    return Settings(
      colorIndex: colorIndex,
      language: language,
      isAnonymous: anonymous,
      animationsDisabled: animationsDisabled,
    );
  }

  Future<void> save() async {
    await SettingsStorage.save(
      colorIndex: colorIndex,
      language: language,
      anonymous: isAnonymous,
      disableAnimations: animationsDisabled,
    );
  }

  void applyTheme(BuildContext context) {
    AppBootstrap.setTheme(
      context,
      ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: color,
          brightness: Brightness.dark,
        ),
      ),
    );
  }

  void applyDisableAnimations(BuildContext context) {
    AppBootstrap.setAnimationsDisabled(context, true);
  }

  static Future<Settings> reset() async {
    final defaultSettings = Settings(
      colorIndex: 0,
      language: Languages.english,
      isAnonymous: false,
      animationsDisabled: false,
    );
    await defaultSettings.save();
    return defaultSettings;
  }
}
