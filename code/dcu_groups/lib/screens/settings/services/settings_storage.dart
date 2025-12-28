import 'package:dcu_groups/constants/languages.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsStorage {
  static const _colorKey = 'theme_color_index';
  static const _languageKey = 'language_index';
  static const _anonymousKey = 'anonymous';

  /// Save settings: color index, language index, anonymous flag
  static Future<void> save({
    required int colorIndex,
    required Languages language,
    required bool anonymous,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_colorKey, colorIndex);
    await prefs.setInt(_languageKey, language.index);
    await prefs.setBool(_anonymousKey, anonymous);
  }

  /// Load color index
  static Future<int> loadColorIndex() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_colorKey) ?? 0;
  }

  /// Load language as enum
  static Future<Languages> loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final index = prefs.getInt(_languageKey) ?? 0;
    return Languages.values[index.clamp(0, Languages.values.length - 1)];
  }

  /// Load anonymous flag
  static Future<bool> loadAnonymous() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_anonymousKey) ?? false;
  }

  /// Clear all settings
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_colorKey);
    await prefs.remove(_languageKey);
    await prefs.remove(_anonymousKey);
  }
}
