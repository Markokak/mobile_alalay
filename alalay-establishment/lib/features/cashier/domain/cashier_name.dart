class CashierName {
  const CashierName({required this.id, required this.name});

  final String id;
  final String name;

  CashierName copyWith({String? name}) =>
      CashierName(id: id, name: name ?? this.name);

  factory CashierName.fromJson(Map<String, dynamic> json) =>
      CashierName(id: json['id'].toString(), name: json['name'] as String);

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  @override
  bool operator ==(Object other) =>
      other is CashierName && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Validation for the cashier list editor.
abstract final class CashierNameRules {
  static const int maxLength = 40;

  /// Returns an error message, or null when [name] is acceptable.
  static String? validate(
    String name,
    Iterable<CashierName> existing, {
    String? ignoreId,
  }) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return 'Enter a name.';
    if (trimmed.length > maxLength) {
      return 'Use $maxLength characters or fewer.';
    }
    final lower = trimmed.toLowerCase();
    final duplicate = existing.any(
      (c) => c.id != ignoreId && c.name.trim().toLowerCase() == lower,
    );
    if (duplicate) return 'This name is already on the list.';
    return null;
  }
}
