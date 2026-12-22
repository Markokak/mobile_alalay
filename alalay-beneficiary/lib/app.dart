import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import 'core/config/app_config.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_palette.dart';
import 'core/theme/app_text_scaler.dart';
import 'core/theme/app_theme.dart';
import 'features/settings/data/settings_repository.dart';
import 'l10n/l10n.dart';

class AlalayBeneficiaryApp extends ConsumerWidget {
  const AlalayBeneficiaryApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final settings = ref.watch(settingsProvider);
    final palette = settings.highContrast
        ? AppPalette.highContrast
        : AppPalette.standard;

    // Month names in dates follow the app language (see ManilaTime).
    Intl.defaultLocale = settings.language.code;

    return MaterialApp.router(
      onGenerateTitle: (context) => context.l10n.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(palette),
      locale: settings.language.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: router,
      builder: (context, child) {
        // The phone's text size times the app's text size setting, capped
        // where layouts stop fitting a 360 dp phone.
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: AppTextScaler(
              system: media.textScaler,
              factor: settings.textSize.factor,
              maxScaleFactor: AppConfig.maxTextScale,
            ),
          ),
          child: child!,
        );
      },
    );
  }
}
