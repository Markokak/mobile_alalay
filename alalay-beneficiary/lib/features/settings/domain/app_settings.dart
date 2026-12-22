import 'dart:ui';

import '../../../core/config/app_config.dart';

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

  /// First start, before the holder picks a language: Filipino when the phone
  /// is set to Filipino (`fil`, or `tl` on older Android), otherwise English.
  static AppLanguage forDevice(Locale? deviceLocale) =>
      switch (deviceLocale?.languageCode) {
        'fil' || 'tl' => AppLanguage.filipino,
        _ => AppLanguage.english,
      };
}

/// Text size picked in Settings. It multiplies the phone's own text size.
enum TextSizeOption {
  standard(1.0),
  large(AppConfig.textSizeLargeFactor),
  largest(AppConfig.textSizeLargestFactor);

  const TextSizeOption(this.factor);

  final double factor;

  static TextSizeOption fromName(String? name) => values.firstWhere(
    (option) => option.name == name,
    orElse: () => TextSizeOption.standard,
  );
}

/// Choices saved on the phone. They are not personal data and stay after
/// sign-out.
class AppSettings {
  const AppSettings({
    this.language = AppLanguage.english,
    this.textSize = TextSizeOption.standard,
    this.highContrast = false,
  });

  final AppLanguage language;
  final TextSizeOption textSize;
  final bool highContrast;

  AppSettings copyWith({
    AppLanguage? language,
    TextSizeOption? textSize,
    bool? highContrast,
  }) => AppSettings(
    language: language ?? this.language,
    textSize: textSize ?? this.textSize,
    highContrast: highContrast ?? this.highContrast,
  );

  @override
  bool operator ==(Object other) =>
      other is AppSettings &&
      other.language == language &&
      other.textSize == textSize &&
      other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(language, textSize, highContrast);
}
