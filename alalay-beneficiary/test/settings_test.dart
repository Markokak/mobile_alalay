import 'package:alalay_beneficiary/core/network/api_client.dart';
import 'package:alalay_beneficiary/core/storage/local_storage_service.dart';
import 'package:alalay_beneficiary/core/theme/app_text_scaler.dart';
import 'package:alalay_beneficiary/features/auth/data/auth_repository.dart';
import 'package:alalay_beneficiary/features/settings/data/settings_repository.dart';
import 'package:alalay_beneficiary/features/settings/domain/app_settings.dart';
import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late LocalStorageService storage;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    storage = LocalStorageService(
      await SharedPreferences.getInstance(),
      const FlutterSecureStorage(),
    );
  });

  group('SettingsRepository', () {
    test('defaults on a first start', () {
      expect(SettingsRepository(storage).load(), const AppSettings());
    });

    test('a first start follows the phone language', () {
      expect(
        SettingsRepository(storage)
            .load(deviceLocale: const Locale('fil', 'PH'))
            .language,
        AppLanguage.filipino,
      );
    });

    test('saved choices load again and beat the phone language', () async {
      const chosen = AppSettings(
        language: AppLanguage.english,
        textSize: TextSizeOption.large,
        highContrast: true,
      );
      await SettingsRepository(storage).save(chosen);
      expect(
        SettingsRepository(storage).load(deviceLocale: const Locale('fil')),
        chosen,
      );
    });

    test('logging out keeps the settings', () async {
      const chosen = AppSettings(
        language: AppLanguage.filipino,
        textSize: TextSizeOption.largest,
      );
      await SettingsRepository(storage).save(chosen);
      final api = ApiClient(Dio(BaseOptions(baseUrl: 'http://api.test/v1')));
      await AuthRepository(api, storage).signOut();
      expect(SettingsRepository(storage).load(), chosen);
    });
  });

  test('SettingsNotifier saves every change on the phone', () async {
    final c = ProviderContainer(
      retry: (_, _) => null,
      overrides: [localStorageProvider.overrideWithValue(storage)],
    );
    addTearDown(c.dispose);
    final notifier = c.read(settingsProvider.notifier);
    await notifier.setLanguage(AppLanguage.filipino);
    await notifier.setTextSize(TextSizeOption.largest);
    await notifier.setHighContrast(true);

    const expected = AppSettings(
      language: AppLanguage.filipino,
      textSize: TextSizeOption.largest,
      highContrast: true,
    );
    expect(c.read(settingsProvider), expected);
    expect(SettingsRepository(storage).load(), expected);
  });

  group('AppTextScaler', () {
    test('multiplies the phone text size by the setting', () {
      final scaler = AppTextScaler(
        system: TextScaler.linear(1.2),
        factor: 1.15,
        maxScaleFactor: 2,
      );
      expect(scaler.scale(16), closeTo(16 * 1.2 * 1.15, 1e-9));
    });

    test('caps the result so screens still fit', () {
      final scaler = AppTextScaler(
        system: TextScaler.linear(2),
        factor: TextSizeOption.largest.factor,
        maxScaleFactor: 2,
      );
      expect(scaler.scale(16), 32);
    });

    test('standard size leaves the phone text size alone', () {
      final scaler = AppTextScaler(
        system: TextScaler.linear(1.3),
        factor: TextSizeOption.standard.factor,
        maxScaleFactor: 2,
      );
      expect(scaler.scale(10), closeTo(13, 1e-9));
    });
  });
}
