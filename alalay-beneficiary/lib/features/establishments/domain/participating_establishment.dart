import 'business_type.dart';

/// One item of `GET /beneficiary/establishments`: an active store. The API
/// returns name, branch and type only.
class ParticipatingEstablishment {
  const ParticipatingEstablishment({
    required this.name,
    required this.branch,
    required this.businessType,
  });

  final String name;
  final String branch;
  final BusinessType businessType;

  /// The API sends no id; name and branch identify a store in the list.
  String get key => '$name\u0000$branch';

  factory ParticipatingEstablishment.fromJson(Map<String, dynamic> json) =>
      ParticipatingEstablishment(
        name: (json['name'] as String?) ?? '',
        branch: (json['branch'] as String?) ?? '',
        businessType: BusinessType.fromJson(json['businessType']),
      );

  Map<String, dynamic> toJson() => {
    'name': name,
    'branch': branch,
    'businessType': businessType.toJson(),
  };
}
