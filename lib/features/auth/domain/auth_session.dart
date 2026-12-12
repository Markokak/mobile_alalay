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

  /// TEMP-BYPASS: establishment details used while login is not validated by
  /// the backend. Replaced by the server record once `POST /auth/login` is
  /// live.
  factory Establishment.provisional(String username) => Establishment(
    id: 'local-${username.trim().toLowerCase()}',
    name: username.trim(),
    branch: '',
    branchCode: '',
    businessType: BusinessType.other,
  );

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
  });

  final Establishment establishment;
  final String username;

  /// True while the login bypass is in use (no backend-issued token).
  final bool provisional;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    establishment: Establishment.fromJson(
      json['establishment'] as Map<String, dynamic>,
    ),
    username: json['username'] as String,
    provisional: json['provisional'] as bool? ?? false,
  );

  Map<String, dynamic> toJson() => {
    'establishment': establishment.toJson(),
    'username': username,
    'provisional': provisional,
  };
}
