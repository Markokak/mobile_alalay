import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/id_masker.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/segmented_tabs.dart';
import '../data/card_registry_repository.dart';
import '../domain/verification_result.dart';
import 'manual_entry_view.dart';
import 'scan_qr_view.dart';
import 'verification_flow.dart';

class VerifyScreen extends ConsumerWidget {
  const VerifyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(verificationFlowProvider.select((s) => s.mode));
    return AppScaffold(
      title: 'Verify card',
      scrollable: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SegmentedTabs(
              labels: const ['Scan QR', 'Enter ID number'],
              icons: const [Icons.qr_code_scanner, Icons.keyboard_outlined],
              selectedIndex: mode == VerifyMode.scan ? 0 : 1,
              onChanged: (i) => ref
                  .read(verificationFlowProvider.notifier)
                  .setMode(i == 0 ? VerifyMode.scan : VerifyMode.manual),
            ),
          ),
          Expanded(
            child: mode == VerifyMode.scan
                ? const ScanQrView()
                : const ManualEntryView(),
          ),
        ],
      ),
    );
  }
}

/// Checks [idNumber] with the registry and opens the result screen.
/// A null [idNumber] means the QR payload could not be read.
Future<void> runVerification(
  BuildContext context,
  WidgetRef ref, {
  required String? idNumber,
  String? unreadablePayload,
}) async {
  final VerificationResult result;
  if (idNumber == null) {
    result = Invalid(
      InvalidReason.unreadable,
      IdMasker.mask(unreadablePayload),
    );
  } else {
    result = await ref.read(cardRegistryRepositoryProvider).verify(idNumber);
  }
  ref.read(verificationFlowProvider.notifier).setResult(result);
  // Not awaited: later steps leave with `go`, which may never complete it.
  if (context.mounted) unawaited(context.push('/verify/result'));
}

/// Applies [AppConfig.qrPayloadParser] and the ID format to a QR payload.
String? idFromQrPayload(String payload) {
  final id = AppConfig.qrPayloadParser(payload);
  if (id == null || !AppConfig.idNumberRegExp.hasMatch(id)) return null;
  return id;
}
