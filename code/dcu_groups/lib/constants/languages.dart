enum Languages { english, irish, spanish, french, german }

extension LanguageExtension on Languages {
  String get displayName {
    switch (this) {
      case Languages.english:
        return 'English';
      case Languages.irish:
        return 'Irish';
      case Languages.spanish:
        return 'Spanish';
      case Languages.french:
        return 'French';
      case Languages.german:
        return 'German';
    }
  }
}
