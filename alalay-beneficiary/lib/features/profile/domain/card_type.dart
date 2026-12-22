/// Card type as the API sends it: `sc` or `pwd`. One app serves both; the UI
/// adapts its badge, colors, issuing office (OSCA or PDAO) and discount text
/// to this value. Labels are in the language files.
enum CardType {
  sc,
  pwd;

  static CardType fromJson(Object? value) => switch (value) {
    'sc' => CardType.sc,
    'pwd' => CardType.pwd,
    _ => throw FormatException('Unknown card type: $value'),
  };

  String toJson() => name;
}
