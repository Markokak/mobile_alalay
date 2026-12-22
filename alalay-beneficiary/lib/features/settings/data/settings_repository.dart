import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../domain/app_settings.dart';

/// Language, text size and high contrast, kept in the phone's preferences.
class SettingsRepository {
  SettingsRepository(this._storage);

  final LocalStorageService _storage;

  static const languageKey = 'settings.language';
  static const textSizeKey = 'settings.textSize';
  static const highContrastKey = 'settings.highContrast';

  /// Saved choices. With no saved language, [deviceLocale] picks one.
  AppSettings load({Locale? deviceLocale}) => AppSettings(
    language:
        AppLanguage.fromCode(_storage.getString(languageKey)) ??
        AppLanguage.forDevice(deviceLocale),
    textSize: TextSizeOption.fromName(_storage.getString(textSizeKey)),
    highContrast: _storage.getBool(highContrastKey) ?? false,
  );

  Future<void> save(AppSettings settings) async {
    await _storage.setString(languageKey, settings.language.code);
    await _storage.setString(textSizeKey, settings.textSize.name);
    await _storage.setBool(highContrastKey, settings.highContrast);
  }
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(localStorageProvider)),
);

/// Settings read before `runApp`, so the first frame has the right language
/// and text size. Overridden in `main()`.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> setLanguage(AppLanguage language) =>
      _update(state.copyWith(language: language));

  Future<void> setTextSize(TextSizeOption textSize) =>
      _update(state.copyWith(textSize: textSize));

  Future<void> setHighContrast(bool highContrast) =>
      _update(state.copyWith(highContrast: highContrast));

  Future<void> _update(AppSettings next) async {
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
