import '../../../core/config/app_config.dart';
import '../../../core/utils/manila_time.dart';
import '../../verify/domain/cardholder.dart';
import 'discount_transaction.dart';

enum DatePreset { all, today, last7, last30, custom }

/// Which days to show. Days are Manila calendar days (date-only UTC
/// values), whatever the phone's time zone.
class DateFilter {
  const DateFilter([this.preset = DatePreset.all]) : from = null, to = null;

  const DateFilter.custom(DateTime this.from, DateTime this.to)
    : preset = DatePreset.custom;

  final DatePreset preset;

  /// First and last day of a custom range, inclusive.
  final DateTime? from;
  final DateTime? to;

  bool get isAll => preset == DatePreset.all;

  bool matches(DateTime instant, DateTime now) {
    final day = ManilaTime.day(instant);
    final today = ManilaTime.day(now);
    DateTime daysAgo(int n) =>
        DateTime.utc(today.year, today.month, today.day - n);
    return switch (preset) {
      DatePreset.all => true,
      DatePreset.today => day == today,
      DatePreset.last7 => !day.isBefore(daysAgo(6)) && !day.isAfter(today),
      DatePreset.last30 => !day.isBefore(daysAgo(29)) && !day.isAfter(today),
      DatePreset.custom => !day.isBefore(from!) && !day.isAfter(to!),
    };
  }

  @override
  bool operator ==(Object other) =>
      other is DateFilter &&
      other.preset == preset &&
      other.from == from &&
      other.to == to;

  @override
  int get hashCode => Object.hash(preset, from, to);
}

/// Search and filters of the Transactions tabs. Pure, so it is unit tested.
class TransactionFilter {
  const TransactionFilter({
    this.query = '',
    this.dates = const DateFilter(),
    this.cardType,
    this.status,
  });

  final String query;
  final DateFilter dates;

  /// Null shows both card types.
  final CardType? cardType;

  /// Null shows every status.
  final ReceiptStatus? status;

  bool get isActive =>
      query.trim().isNotEmpty ||
      !dates.isAll ||
      cardType != null ||
      status != null;

  TransactionFilter copyWith({
    String? query,
    DateFilter? dates,
    CardType? cardType,
    bool clearCardType = false,
    ReceiptStatus? status,
    bool clearStatus = false,
  }) => TransactionFilter(
    query: query ?? this.query,
    dates: dates ?? this.dates,
    cardType: clearCardType ? null : cardType ?? this.cardType,
    status: clearStatus ? null : status ?? this.status,
  );

  /// Matches the reference, the cardholder name (when names are shown), the
  /// visible part of the masked card number, and the OR number when
  /// [includeOrNumber] is set.
  bool matchesQuery(DiscountTransaction t, {bool includeOrNumber = false}) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    bool has(String? value) => value != null && value.toLowerCase().contains(q);
    return has(t.reference) ||
        (AppConfig.showCardholderName && has(t.cardholderName)) ||
        has(t.cardholderId) ||
        (includeOrNumber && has(t.receiptNumber));
  }

  /// The Discount History tab: every filter, newest first.
  List<DiscountTransaction> discounts(
    List<DiscountTransaction> items,
    DateTime now,
  ) =>
      items
          .where(
            (t) =>
                dates.matches(t.createdAt, now) &&
                (cardType == null || t.cardType == cardType) &&
                (status == null || t.receiptStatus == status) &&
                matchesQuery(t),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  /// The Receipts tab: records with a receipt photo, by date and search
  /// (reference, OR number or name), newest first.
  List<DiscountTransaction> receipts(
    List<DiscountTransaction> items,
    DateTime now,
  ) =>
      items
          .where(
            (t) =>
                t.hasReceiptImage &&
                dates.matches(t.createdAt, now) &&
                matchesQuery(t, includeOrNumber: true),
          )
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}

/// Groups transactions by Manila day, newest day first; each day keeps the
/// order it was given.
List<(DateTime day, List<DiscountTransaction> items)> groupByManilaDay(
  List<DiscountTransaction> items,
) {
  final groups = <DateTime, List<DiscountTransaction>>{};
  for (final t in items) {
    groups.putIfAbsent(ManilaTime.day(t.createdAt), () => []).add(t);
  }
  final days = groups.keys.toList()..sort((a, b) => b.compareTo(a));
  return [for (final d in days) (d, groups[d]!)];
}
