import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/primary_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../../cashier/data/cashier_list_repository.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../transactions/domain/discount_transaction.dart';
import '../../verify/presentation/verification_flow.dart';
import '../domain/discount_rules.dart';
import '../domain/ocr_result.dart';

class ConfirmReceiptScreen extends ConsumerStatefulWidget {
  const ConfirmReceiptScreen({super.key});

  @override
  ConsumerState<ConfirmReceiptScreen> createState() =>
      _ConfirmReceiptScreenState();
}

class _ConfirmReceiptScreenState extends ConsumerState<ConfirmReceiptScreen> {
  late final OcrResult _ocr;
  late final DiscountType _ocrType;
  late final TextEditingController _total;
  late final TextEditingController _discount;
  late DiscountType _type;
  late Set<ItemCategory> _categories;

  bool _saving = false;
  String? _saveError;
  List<RuleIssue> _blocking = const [];

  bool get _editable => AppConfig.allowCashierOcrCorrection;

  @override
  void initState() {
    super.initState();
    final ocr = ref.read(verificationFlowProvider).ocr!;
    _ocr = ocr;
    _ocrType = DiscountRules.classify(has5: ocr.has5, has20: ocr.has20);
    _type = _ocrType;
    _total = TextEditingController(text: Money.toPlain(ocr.totalCentavos));
    _discount = TextEditingController(
      text: Money.toPlain(ocr.discountCentavos),
    );
    _categories = ocr.categories.toSet();
  }

  @override
  void dispose() {
    _total.dispose();
    _discount.dispose();
    super.dispose();
  }

  int get _totalCentavos => Money.parseToCentavos(_total.text)?.abs() ?? 0;
  int get _discountCentavos =>
      Money.parseToCentavos(_discount.text)?.abs() ?? 0;

  bool get _totalCorrected => _totalCentavos != _ocr.totalCentavos;
  bool get _discountCorrected => _discountCentavos != _ocr.discountCentavos;
  bool get _typeCorrected => _type != _ocrType;
  bool get _categoriesCorrected =>
      _categories.length != _ocr.categories.length ||
      !_categories.containsAll(_ocr.categories);
  bool get _anyCorrected =>
      _totalCorrected ||
      _discountCorrected ||
      _typeCorrected ||
      _categoriesCorrected;

  int get _bnpcPortion => DiscountRules.bnpcPortion(
    type: _type,
    discountCentavos: _discountCentavos,
    ocrFivePercentCentavos: _ocr.fivePercentDiscountCentavos,
  );

  List<RuleIssue> _issues(int usedBnpc) => DiscountRules.validate(
    totalCentavos: _totalCentavos,
    discountCentavos: _discountCentavos,
    discountType: _type,
    twentyPercentLineCount: _ocr.twentyPercentLineCount,
    usedBnpcThisWeekCentavos: usedBnpc,
    bnpcPortionCentavos: _bnpcPortion,
  );

  Future<void> _retake() async {
    final path = ref.read(verificationFlowProvider).receiptImagePath;
    ref.read(verificationFlowProvider.notifier).clearReceipt();
    if (path != null) {
      try {
        await File(path).delete();
      } on FileSystemException {
        // Temporary file.
      }
    }
    if (mounted) context.pop();
  }

  Future<void> _save() async {
    final flow = ref.read(verificationFlowProvider);
    final valid = flow.valid;
    final session = ref.read(authSessionProvider);
    final cashier = ref.read(currentCashierProvider);
    if (valid == null || session == null || cashier == null) return;
    final cardholder = valid.cardholder;

    final issues = _issues(cardholder.currentWeekBnpcDiscountCentavos);
    final blocking = issues
        .where((i) => i.severity == RuleSeverity.blocking)
        .toList();
    setState(() {
      _blocking = blocking;
      _saveError = null;
    });
    if (blocking.isNotEmpty) return;

    setState(() => _saving = true);
    final repo = ref.read(transactionRepositoryProvider);
    try {
      final receiptNumber = _ocr.receiptNumber;
      if (AppConfig.enableDuplicateReceiptCheck &&
          receiptNumber != null &&
          await repo.isDuplicateReceipt(receiptNumber)) {
        setState(
          () => _blocking = const [
            RuleIssue(
              RuleSeverity.blocking,
              'duplicate_receipt',
              'This receipt number was already recorded at this store.',
            ),
          ],
        );
        return;
      }

      final status = DiscountRules.statusFor(_type);
      final flags = <String>[
        if (_type == DiscountType.mixed) TransactionFlags.mixedDiscount,
        if (issues.any((i) => i.code == 'bnpc_cap'))
          TransactionFlags.bnpcWeeklyCapExceeded,
        if (_anyCorrected) TransactionFlags.cashierCorrected,
      ];

      final saved = await repo.create(
        NewTransaction(
          clientReference: flow.clientReference!,
          cardholder: cardholder,
          establishmentId: session.establishment.id,
          cashierName: cashier.name,
          totalCentavos: _totalCentavos,
          discountCentavos: _discountCentavos,
          discountType: _type,
          itemCategories: ItemCategory.values
              .where(_categories.contains)
              .toList(),
          receiptStatus: status,
          cashierCorrected: _anyCorrected,
          flags: flags,
          receiptNumber: AppConfig.enableDuplicateReceiptCheck
              ? receiptNumber
              : null,
          receiptImagePath: flow.receiptImagePath,
        ),
      );

      // The picker's temporary file is no longer needed: a kept photo was
      // copied to app storage by the repository.
      final temp = flow.receiptImagePath;
      if (temp != null && temp != saved.receiptImagePath) {
        try {
          await File(temp).delete();
        } on FileSystemException {
          // Temporary file.
        }
      }

      ref.read(transactionsProvider.notifier).addLocal(saved);
      ref.read(verificationFlowProvider.notifier).setSaved(saved);
      if (mounted) context.go('/verify/saved');
    } on ApiException catch (e) {
      final provisional = ref.read(authSessionProvider)?.provisional ?? false;
      setState(() {
        _saveError = provisional && e.type == ApiErrorType.unauthorized
            ? 'Saving needs a server sign-in. This build uses the temporary '
                  'login, which the server does not accept.'
            : e.userMessage;
      });
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _showImage() {
    final flow = ref.read(verificationFlowProvider);
    final image = _receiptImage(flow, fit: BoxFit.contain);
    if (image == null) return;
    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          children: [
            InteractiveViewer(maxScale: 5, child: image),
            Positioned(
              right: 4,
              top: 4,
              child: IconButton.filledTonal(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _receiptImage(
    VerificationFlowState flow, {
    BoxFit fit = BoxFit.cover,
  }) {
    if (flow.receiptImagePath != null) {
      return Image.file(
        File(flow.receiptImagePath!),
        fit: fit,
        semanticLabel: 'Receipt photo',
      );
    }
    if (flow.receiptImageBytes != null) {
      return Image.memory(
        flow.receiptImageBytes!,
        fit: fit,
        semanticLabel: 'Receipt photo',
      );
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final flow = ref.watch(verificationFlowProvider);
    final valid = flow.valid;
    if (valid == null || flow.ocr == null) return const SizedBox.shrink();

    final usedBnpc = valid.cardholder.currentWeekBnpcDiscountCentavos;
    final warnings = _issues(usedBnpc)
        .where((i) => i.severity == RuleSeverity.warning)
        .toList();
    final preview = _receiptImage(flow);

    return AppScaffold(
      title: 'Confirm receipt values',
      onBack: _saving ? null : _retake,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (preview != null)
            Semantics(
              button: true,
              label: 'Receipt photo. Tap to enlarge.',
              child: GestureDetector(
                onTap: _showImage,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(AppDimens.radiusCard),
                  child: SizedBox(
                    height: 180,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        preview,
                        const Positioned(
                          right: 8,
                          bottom: 8,
                          child: CircleAvatar(
                            backgroundColor: Colors.black54,
                            child: Icon(Icons.zoom_in, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const SizedBox(height: 16),
          if (_type == DiscountType.mixed) ...[
            const StatusBanner(
              tone: BannerTone.warning,
              title: 'Needs review',
              message:
                  'This receipt mixes 5% and 20% discounts. '
                  'It will be saved for review.',
            ),
            const SizedBox(height: 12),
          ],
          for (final w in warnings) ...[
            StatusBanner(
              tone: BannerTone.warning,
              title: 'Weekly BNPC limit',
              message: w.message,
            ),
            const SizedBox(height: 12),
          ],
          for (final b in _blocking) ...[
            StatusBanner(
              tone: BannerTone.error,
              title: 'Check the values',
              message: b.message,
            ),
            const SizedBox(height: 12),
          ],
          if (_saveError != null) ...[
            StatusBanner(
              tone: BannerTone.error,
              title: 'Not saved',
              message: _saveError,
            ),
            const SizedBox(height: 12),
          ],
          InfoCard(
            heading: 'Receipt values',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                KeyValueRow(
                  label: 'Card type',
                  valueWidget: CardTypeBadge(
                    cardType: valid.cardholder.cardType,
                  ),
                ),
                const SizedBox(height: 8),
                _AmountField(
                  label: 'Total',
                  controller: _total,
                  enabled: _editable && !_saving,
                  corrected: _totalCorrected,
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 14),
                _AmountField(
                  label: 'Discount',
                  controller: _discount,
                  enabled: _editable && !_saving,
                  corrected: _discountCorrected,
                  onChanged: () => setState(() {}),
                ),
                const SizedBox(height: 16),
                _FieldLabel(label: 'Discount type', corrected: _typeCorrected),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in DiscountType.values)
                      ChoiceChip(
                        label: Text(switch (t) {
                          DiscountType.twenty => '20%',
                          DiscountType.five => '5%',
                          DiscountType.mixed => 'Mixed',
                        }),
                        selected: _type == t,
                        onSelected: _editable && !_saving
                            ? (_) => setState(() => _type = t)
                            : null,
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                _FieldLabel(
                  label: 'Item categories',
                  corrected: _categoriesCorrected,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in ItemCategory.values)
                      if (_editable || _categories.contains(c))
                        FilterChip(
                          label: Text(c.label),
                          selected: _categories.contains(c),
                          onSelected: _editable && !_saving
                              ? (on) => setState(
                                  () => on
                                      ? _categories.add(c)
                                      : _categories.remove(c),
                                )
                              : null,
                        ),
                  ],
                ),
                if (!_editable) ...[
                  const SizedBox(height: 12),
                  Text(
                    'These values come from the photo. If any is wrong, '
                    'retake the photo.',
                    style: AppTextStyles.muted,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottom: Row(
        children: [
          Expanded(
            child: OutlinedAppButton(
              label: 'Retake',
              icon: Icons.replay,
              onPressed: _saving ? null : _retake,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: PrimaryButton(
              label: 'Save transaction',
              loading: _saving,
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel({required this.label, required this.corrected});
  final String label;
  final bool corrected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: AppTextStyles.bodyStrong),
        if (corrected) const _CorrectedMarker(),
      ],
    );
  }
}

class _CorrectedMarker extends StatelessWidget {
  const _CorrectedMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.warningBackground,
        borderRadius: BorderRadius.circular(AppDimens.radiusBadge),
      ),
      child: Text(
        'Corrected by cashier',
        style: AppTextStyles.badge.copyWith(color: AppColors.warningForeground),
      ),
    );
  }
}

class _AmountField extends StatelessWidget {
  const _AmountField({
    required this.label,
    required this.controller,
    required this.enabled,
    required this.corrected,
    required this.onChanged,
  });

  final String label;
  final TextEditingController controller;
  final bool enabled;
  final bool corrected;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _FieldLabel(label: label, corrected: corrected),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          enabled: enabled,
          readOnly: !enabled,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
          ],
          style: AppTextStyles.subtitle,
          decoration: InputDecoration(
            prefixText: '₱ ',
            prefixStyle: AppTextStyles.subtitle,
            semanticCounterText: label,
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
          validator: (v) => Money.parseToCentavos(v ?? '') == null
              ? 'Enter an amount, for example 1250.00.'
              : null,
          onChanged: (_) => onChanged(),
        ),
      ],
    );
  }
}
