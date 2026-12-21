enum BusinessType {
  pharmacy,
  grocery,
  restaurant,
  retail,
  other;

  String get label => switch (this) {
    BusinessType.pharmacy => 'Pharmacy',
    BusinessType.grocery => 'Grocery',
    BusinessType.restaurant => 'Restaurant',
    BusinessType.retail => 'Retail',
    BusinessType.other => 'Not set',
  };

  static BusinessType fromJson(Object? value) {
    final v = value?.toString().toLowerCase().trim();
    for (final t in BusinessType.values) {
      if (t.name == v) return t;
    }
    return BusinessType.other;
  }

  String toJson() => name;
}

class Establishment {
  const Establishment({
    required this.id,
    required this.name,
    required this.branch,
    required this.branchCode,
    required this.businessType,
  });

  final String id;
  final String name;
  final String branch;
  final String branchCode;
  final BusinessType businessType;

  factory Establishment.fromJson(Map<String, dynamic> json) => Establishment(
    id: json['id'].toString(),
    name: (json['name'] as String?) ?? '',
    branch: (json['branch'] as String?) ?? '',
    branchCode: (json['branchCode'] as String?) ?? '',
    businessType: BusinessType.fromJson(json['businessType']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'branch': branch,
    'branchCode': branchCode,
    'businessType': businessType.toJson(),
  };
}

/// Active signed-in session. The token itself lives in secure storage.
class AuthSession {
  const AuthSession({
    required this.establishment,
    required this.username,
    required this.provisional,
    this.expiresAt,
  });

  final Establishment establishment;
  final String username;

  /// True when the server signed in with its temporary bypass
  /// (`authMode: "bypass"`): the token is real but the password was not
  /// checked.
  final bool provisional;

  /// When the session token expires, as reported by the server.
  final DateTime? expiresAt;

  bool get isExpired =>
      expiresAt != null && !DateTime.now().isBefore(expiresAt!);

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    establishment: Establishment.fromJson(
      json['establishment'] as Map<String, dynamic>,
    ),
    username: json['username'] as String,
    provisional: json['provisional'] as bool? ?? false,
    expiresAt: DateTime.tryParse(json['expiresAt'] as String? ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'establishment': establishment.toJson(),
    'username': username,
    'provisional': provisional,
    'expiresAt': expiresAt?.toUtc().toIso8601String(),
  };
}
