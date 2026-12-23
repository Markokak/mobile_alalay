import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/router/app_router.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/choice_segments.dart';
import '../../../l10n/l10n.dart';
import '../data/card_registry_repository.dart';
import '../domain/verification_result.dart';
import 'manual_entry_view.dart';
import 'scan_qr_view.dart';
import 'verification_flow.dart';

/// Verify tab (design 03 and 05): "Scan ID" and "Enter ID number". The
/// number's SC- or PWD- prefix gives the card type, so there is no separate
/// card type choice.
class VerifyScreen extends ConsumerWidget {
  const VerifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final mode = ref.watch(verificationFlowProvider.select((s) => s.mode));
    // The tabs scroll with the tab's content, so with large text the
    // camera or the form is not squeezed under them.
    final tabs = ChoiceSegments<VerifyMode>(
      options: [
        ChoiceOption(VerifyMode.scan, l10n.verifyTabScan),
        ChoiceOption(VerifyMode.manual, l10n.verifyTabType),
      ],
      selected: mode,
      onChanged: (m) => ref.read(verificationFlowProvider.notifier).setMode(m),
    );
    return AppScaffold(
      title: l10n.verifyTitle,
      scrollable: false,
      body: mode == VerifyMode.scan
          ? ScanQrView(header: tabs)
          : ManualEntryView(header: tabs),
    );
  }
}

/// Checks [idNumber] with the registry and opens the result screen.
/// A null [idNumber] means the QR code held no usable ID number.
Future<void> runVerification(
  BuildContext context,
  WidgetRef ref, {
  required String? idNumber,
}) async {
  final VerificationResult result;
  if (idNumber == null) {
    // Nothing from an unreadable payload is shown or kept.
    result = const Invalid(InvalidReason.unreadable, null);
  } else {
    result = await ref.read(cardRegistryRepositoryProvider).verify(idNumber);
  }
  ref.read(verificationFlowProvider.notifier).setResult(result);
  // Not awaited: later steps leave with `go`, which may never complete it.
  if (context.mounted) unawaited(context.push(VerifyRoutes.result));
}

/// Applies [AppConfig.qrPayloadParser] and the ID format to a QR payload.
/// The test tool for the printed mock cards uses this same function
/// (alalay-beneficiary/tool/mock_card_qr).
String? idFromQrPayload(String payload) {
  final id = AppConfig.qrPayloadParser(payload);
  if (id == null || !AppConfig.idNumberRegExp.hasMatch(id)) return null;
  return id;
}
