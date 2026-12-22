import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/local_storage_service.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/settings/data/settings_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorageService(prefs, const FlutterSecureStorage());

  // Language, text size and contrast are read before the first frame so it
  // already looks right. Without a saved language the phone's picks one.
  final settings = SettingsRepository(storage)
      .load(deviceLocale: PlatformDispatcher.instance.locale);

  // Restore the saved session (dropping it when expired) before the first
  // frame so the router starts on the right screen.
  final bootstrap = ProviderContainer(
    overrides: [localStorageProvider.overrideWithValue(storage)],
  );
  final session = await bootstrap.read(authRepositoryProvider).restore();
  bootstrap.dispose();

  runApp(
    ProviderScope(
      // ApiClient already retries failed reads, and every screen has a
      // "Try again" button, so Riverpod's own automatic retry is off.
      retry: (_, _) => null,
      overrides: [
        localStorageProvider.overrideWithValue(storage),
        initialSessionProvider.overrideWithValue(session),
        initialSettingsProvider.overrideWithValue(settings),
      ],
      child: const AlalayBeneficiaryApp(),
    ),
  );
}
