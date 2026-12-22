import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/storage/local_storage_service.dart';
import '../domain/app_settings.dart';

/// The display language, kept in the phone's preferences.
class SettingsRepository {
  SettingsRepository(this._storage);

  final LocalStorageService _storage;

  static const languageKey = 'settings.language';

  /// Saved choices. With no saved language, [deviceLocale] picks one.
  AppSettings load({Locale? deviceLocale}) => AppSettings(
    language:
        AppLanguage.fromCode(_storage.getString(languageKey)) ??
        AppLanguage.forDevice(deviceLocale),
  );

  Future<void> save(AppSettings settings) =>
      _storage.setString(languageKey, settings.language.code);
}

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(localStorageProvider)),
);

/// Settings read before `runApp`, so the first frame has the right
/// language. Overridden in `main()`.
final initialSettingsProvider = Provider<AppSettings>(
  (ref) => const AppSettings(),
);

class SettingsNotifier extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.read(initialSettingsProvider);

  Future<void> setLanguage(AppLanguage language) async {
    final next = state.copyWith(language: language);
    state = next;
    await ref.read(settingsRepositoryProvider).save(next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, AppSettings>(
  SettingsNotifier.new,
);
