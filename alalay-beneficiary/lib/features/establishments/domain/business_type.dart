/// Store type as the API sends it (backend `BUSINESS_TYPES`). Labels are in
/// the language files.
enum BusinessType {
  pharmacy,
  grocery,
  restaurant,
  other;

  /// Unknown values read as [other], so a new type on the server does not
  /// break the list.
  static BusinessType fromJson(Object? value) => values.firstWhere(
    (type) => type.name == value,
    orElse: () => BusinessType.other,
  );

  String toJson() => name;
}
