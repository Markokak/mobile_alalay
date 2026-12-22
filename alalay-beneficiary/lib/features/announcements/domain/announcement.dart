/// One item of `GET /announcements`. Posted through the Web Portal.
class Announcement {
  const Announcement({
    required this.id,
    required this.title,
    required this.body,
    required this.targetCardType,
    required this.createdAt,
    this.barangay,
    this.source,
  });

  final String id;
  final String title;
  final String body;

  /// `all`, `sc` or `pwd`.
  final String targetCardType;

  /// Null for every barangay.
  final String? barangay;

  /// `lgu`, `osca` or `pdao`.
  final String? source;

  /// UTC instant.
  final DateTime createdAt;

  String? get sourceLabel => switch (source) {
    'lgu' => 'Quezon City LGU',
    'osca' => 'OSCA',
    'pdao' => 'PDAO',
    _ => null,
  };

  factory Announcement.fromJson(Map<String, dynamic> json) => Announcement(
    id: json['id'].toString(),
    title: (json['title'] as String?) ?? '',
    body: (json['body'] as String?) ?? '',
    targetCardType: (json['targetCardType'] as String?) ?? 'all',
    barangay: json['barangay'] as String?,
    source: json['source'] as String?,
    createdAt: DateTime.parse(json['createdAt'] as String).toUtc(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'targetCardType': targetCardType,
    'barangay': barangay,
    'source': source,
    'createdAt': createdAt.toIso8601String(),
  };
}
