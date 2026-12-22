import 'dart:ui';

/// Display language. English is the template; Filipino follows it.
enum AppLanguage {
  english('en'),
  filipino('fil');

  const AppLanguage(this.code);

  /// Locale code for Flutter and for date formats.
  final String code;

  Locale get locale => Locale(code);

  static AppLanguage? fromCode(String? code) {
    for (final language in values) {
      if (language.code == code) return language;
    }
    return null;
  }

  /// First start, before anyone picks a language: Filipino when the phone is
  /// set to Filipino (`fil`, or `tl` on older Android), otherwise English.
  static AppLanguage forDevice(Locale? deviceLocale) =>
      switch (deviceLocale?.languageCode) {
        'fil' || 'tl' => AppLanguage.filipino,
        _ => AppLanguage.english,
      };
}

/// Choices saved on the phone. Not personal data; they stay after log out.
class AppSettings {
  const AppSettings({this.language = AppLanguage.english});

  final AppLanguage language;

  AppSettings copyWith({AppLanguage? language}) =>
      AppSettings(language: language ?? this.language);

  @override
  bool operator ==(Object other) =>
      other is AppSettings && other.language == language;

  @override
  int get hashCode => language.hashCode;
}
