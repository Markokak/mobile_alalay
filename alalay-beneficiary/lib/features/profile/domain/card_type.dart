/// Card type as the API sends it: `sc` or `pwd`. One app serves both; the UI
/// adapts its badge, accent colour and discount text to this value.
enum CardType {
  sc,
  pwd;

  String get label => switch (this) {
    CardType.sc => 'Senior Citizen',
    CardType.pwd => 'Person with Disability',
  };

  String get shortLabel => switch (this) {
    CardType.sc => 'SC',
    CardType.pwd => 'PWD',
  };

  static CardType fromJson(Object? value) => switch (value) {
    'sc' => CardType.sc,
    'pwd' => CardType.pwd,
    _ => throw FormatException('Unknown card type: $value'),
  };

  String toJson() => name;
}
