import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/storage/local_storage_service.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final prefs = await SharedPreferences.getInstance();
  final storage = LocalStorageService(prefs, const FlutterSecureStorage());

  // Restore the saved session (dropping it when expired) before the first
  // frame so the router starts on the right screen.
  final bootstrap = ProviderContainer(
    overrides: [localStorageProvider.overrideWithValue(storage)],
  );
  final session = await bootstrap.read(authRepositoryProvider).restore();
  bootstrap.dispose();

  runApp(
    ProviderScope(
      overrides: [
        localStorageProvider.overrideWithValue(storage),
        initialSessionProvider.overrideWithValue(session),
      ],
      child: const AlalayBeneficiaryApp(),
    ),
  );
}
