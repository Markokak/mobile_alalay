/// `GET /beneficiary/bnpc-usage` (also `cardholder.bnpcWeek` in the profile):
/// BNPC (5%) discount used in the current business week. The server computes
/// everything; the app only displays it.
class BnpcWeek {
  const BnpcWeek({
    required this.weekStart,
    required this.weekEnd,
    required this.usedCentavos,
    required this.capCentavos,
    required this.remainingCentavos,
    required this.transactionCount,
  });

  /// Start of the week (inclusive), a UTC instant.
  final DateTime weekStart;

  /// Start of the next week (exclusive), a UTC instant.
  final DateTime weekEnd;
  final int usedCentavos;
  final int capCentavos;
  final int remainingCentavos;
  final int transactionCount;

  /// Share of the cap used, 0.0 to 1.0, for the progress bar.
  double get usedFraction {
    if (capCentavos <= 0) return usedCentavos > 0 ? 1 : 0;
    return (usedCentavos / capCentavos).clamp(0.0, 1.0);
  }

  bool get isCapReached => capCentavos > 0 && remainingCentavos <= 0;

  factory BnpcWeek.fromJson(Map<String, dynamic> json) => BnpcWeek(
    weekStart: DateTime.parse(json['weekStart'] as String).toUtc(),
    weekEnd: DateTime.parse(json['weekEnd'] as String).toUtc(),
    usedCentavos: (json['usedCentavos'] as num).toInt(),
    capCentavos: (json['capCentavos'] as num).toInt(),
    remainingCentavos: (json['remainingCentavos'] as num).toInt(),
    transactionCount: (json['transactionCount'] as num?)?.toInt() ?? 0,
  );

  Map<String, dynamic> toJson() => {
    'weekStart': weekStart.toIso8601String(),
    'weekEnd': weekEnd.toIso8601String(),
    'usedCentavos': usedCentavos,
    'capCentavos': capCentavos,
    'remainingCentavos': remainingCentavos,
    'transactionCount': transactionCount,
  };
}
