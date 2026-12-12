import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/local_storage_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_format.dart';
import '../../../core/utils/money.dart';
import '../../../core/widgets/app_scaffold.dart';
import '../../../core/widgets/card_type_badge.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/key_value_row.dart';
import '../../../core/widgets/outlined_app_button.dart';
import '../../../core/widgets/status_banner.dart';
import '../../auth/data/auth_repository.dart';
import '../data/transaction_repository.dart';
import '../domain/discount_transaction.dart';

final transactionDetailsProvider = FutureProvider.autoDispose
    .family<DiscountTransaction?, String>((ref, reference) async {
      final session = ref.watch(authSessionProvider);
      if (session == null) return null;
      final cached = ref
          .watch(transactionsProvider)
          .value
          ?.items
          .where((t) => t.reference == reference)
          .firstOrNull;
      if (cached != null) return cached;
      return ref
          .read(transactionRepositoryProvider)
          .fetchOne(session.establishment.id, reference);
    });

/// Read-only record of one transaction.
class TransactionDetailsScreen extends ConsumerWidget {
  const TransactionDetailsScreen({super.key, required this.reference});

  final String reference;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final details = ref.watch(transactionDetailsProvider(reference));

    return AppScaffold(
      title: 'Transaction details',
      onBack: () => context.pop(),
      body: details.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(40),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => const StatusBanner(
          tone: BannerTone.error,
          title: 'Could not load this transaction.',
        ),
        data: (tx) => tx == null
            ? const StatusBanner(
                tone: BannerTone.info,
                title: 'Transaction not found',
                message:
                    'It may belong to another establishment or be older '
                    'than the saved history.',
              )
            : _Details(tx: tx),
      ),
    );
  }
}

class _Details extends ConsumerWidget {
  const _Details({required this.tx});
  final DiscountTransaction tx;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final needsReview = tx.receiptStatus == ReceiptStatus.needsReview;
    final canCorrect =
        AppConfig.allowSameDayCorrection &&
        AppDates.isSameDay(tx.createdAt, DateTime.now());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SelectableText(tx.reference, style: AppTextStyles.title),
            if (needsReview)
              AppBadge.needsReview()
            else
              const AppBadge(
                label: 'Recorded',
                background: AppColors.successBackground,
                foreground: AppColors.successForeground,
              ),
          ],
        ),
        const SizedBox(height: 16),
        InfoCard(
          heading: 'Cardholder',
          child: Column(
            children: [
              if (AppConfig.showCardholderName && tx.cardholderName != null)
                KeyValueRow(label: 'Cardholder', value: tx.cardholderName!),
              KeyValueRow(label: 'ID number', value: tx.cardholderId),
              KeyValueRow(
                label: 'Card type',
                valueWidget: CardTypeBadge(cardType: tx.cardType),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InfoCard(
          heading: 'Receipt',
          child: Column(
            children: [
              KeyValueRow(
                label: 'Total',
                value: Money.format(tx.totalCentavos),
              ),
              KeyValueRow(
                label: 'Discount',
                value: '− ${Money.format(tx.discountCentavos)}',
                valueStyle: AppTextStyles.bodyStrong.copyWith(
                  color: AppColors.successForeground,
                ),
              ),
              KeyValueRow(label: 'Discount type', value: tx.discountType.label),
              KeyValueRow(
                label: 'Item categories',
                value: tx.itemCategories.isEmpty
                    ? '—'
                    : tx.itemCategories.map((c) => c.label).join(', '),
              ),
              KeyValueRow(label: 'Status', value: tx.receiptStatus.label),
              KeyValueRow(
                label: 'Corrected by cashier',
                value: tx.cashierCorrected ? 'Yes' : 'No',
              ),
              if (tx.flags.isNotEmpty)
                KeyValueRow(
                  label: 'Flags',
                  value: tx.flags.map(_flagLabel).join(', '),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        InfoCard(
          heading: 'Recorded',
          child: Column(
            children: [
              KeyValueRow(label: 'Cashier', value: tx.cashierName),
              KeyValueRow(
                label: 'Date and time',
                value: AppDates.dateTime(tx.createdAt),
              ),
            ],
          ),
        ),
        if (tx.receiptImagePath != null) ...[
          const SizedBox(height: 12),
          InfoCard(
            heading: 'Receipt photo',
            child: _ReceiptPhoto(path: tx.receiptImagePath!),
          ),
        ],
        if (canCorrect) ...[
          const SizedBox(height: 16),
          OutlinedAppButton(
            label: 'Correct values',
            icon: Icons.edit_outlined,
            onPressed: () => _correct(context, ref),
          ),
        ],
      ],
    );
  }

  static String _flagLabel(String flag) => switch (flag) {
    TransactionFlags.mixedDiscount => 'Mixed 5% and 20%',
    TransactionFlags.bnpcWeeklyCapExceeded => 'Past weekly BNPC limit',
    TransactionFlags.cashierCorrected => 'Values corrected',
    _ => flag,
  };

  /// Same-day correction, only when [AppConfig.allowSameDayCorrection].
  Future<void> _correct(BuildContext context, WidgetRef ref) async {
    final total = TextEditingController(text: Money.toPlain(tx.totalCentavos));
    final discount = TextEditingController(
      text: Money.toPlain(tx.discountCentavos),
    );
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Correct values'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: total,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Total'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: discount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: const InputDecoration(labelText: 'Discount'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    final t = Money.parseToCentavos(total.text)?.abs();
    final d = Money.parseToCentavos(discount.text)?.abs();
    total.dispose();
    discount.dispose();
    if (ok != true || t == null || d == null || d > t) return;
    try {
      final updated = await ref
          .read(transactionRepositoryProvider)
          .correct(tx, totalCentavos: t, discountCentavos: d);
      ref.read(transactionsProvider.notifier).replaceLocal(updated);
    } on ApiException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.userMessage)));
      }
    }
  }
}

class _ReceiptPhoto extends ConsumerWidget {
  const _ReceiptPhoto({required this.path});
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget image;
    if (!path.startsWith('http') && File(path).existsSync()) {
      image = Image.file(File(path), semanticLabel: 'Receipt photo');
    } else if (path.startsWith('http') || path.startsWith('/')) {
      final url = ref.read(apiClientProvider).resolve(path);
      image = FutureBuilder<String?>(
        future: ref.read(localStorageProvider).readSessionToken(),
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          final token = snapshot.data;
          return Image.network(
            url,
            semanticLabel: 'Receipt photo',
            headers: token == null ? null : {'Authorization': 'Bearer $token'},
            errorBuilder: (_, _, _) => Text(
              'The photo could not be loaded.',
              style: AppTextStyles.muted,
            ),
          );
        },
      );
    } else {
      image = Text(
        'The photo is no longer on this device.',
        style: AppTextStyles.muted,
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimens.radiusInput),
      child: image,
    );
  }
}
