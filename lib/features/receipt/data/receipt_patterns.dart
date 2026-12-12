/// Regular expressions used to read receipt text. Kept in one place so they
/// can be tuned against real receipts without touching the parser logic.
abstract final class ReceiptPatterns {
  /// A money amount with exactly two decimals, optionally preceded by a
  /// currency marker. Thousands are separated by commas; spaces are not
  /// accepted because they would merge a quantity column into the amount
  /// ("2 120.00"). The two-decimal rule avoids reading quantities, dates and
  /// percentages. OCR sometimes reads the decimal point as a comma.
  static final RegExp amount = RegExp(
    r'(?<![\d.,])(\d{1,3}(?:,\d{3})+|\d+)[.,](\d{2})(?![\d%])',
  );

  /// Final amount the customer pays, best match first.
  static final List<RegExp> totalKeywords = [
    RegExp(r'\b(TOTAL\s+)?AMOUNT\s+DUE\b', caseSensitive: false),
    RegExp(r'\bTOTAL\s+DUE\b', caseSensitive: false),
    RegExp(r'\bGRAND\s+TOTAL\b', caseSensitive: false),
    RegExp(r'\bNET\s+(TOTAL|AMOUNT)\b', caseSensitive: false),
    RegExp(r'\bTOTAL\b', caseSensitive: false),
  ];

  /// Lines that mention TOTAL but are not the amount due.
  static final RegExp totalExclusions = RegExp(
    r'SUB\s*-?\s*TOTAL|TOTAL\s+(ITEMS?|QTY|QUANTITY|DISC(OUNT)?S?|SAVINGS|VAT|SALES)|VAT|ITEMS?\s+SOLD',
    caseSensitive: false,
  );

  /// Discount lines.
  static final RegExp discountLine = RegExp(
    r'\bSC\s*/?\s*PWD\b|\bSC\s*DISC|\bPWD\s*DISC|\bSENIOR\b|\bSR\.?\s*CIT|\bPWD\b|\bBNPC\b|\bDISC(OUNT)?\b|\bLESS\b',
    caseSensitive: false,
  );

  /// Discount-looking lines that are not discounts (VAT-exempt sales, etc.).
  static final RegExp discountExclusions = RegExp(
    r'\bVAT\b|EXEMPT|ZERO\s*-?\s*RATED|\bTIN\b|\bID\s*(NO|#)|SIGNATURE|\bNAME\b|TOTAL\s+DISC',
    caseSensitive: false,
  );

  /// 20% markers: the rate itself, or SC / PWD wording.
  static final RegExp twentyPercent = RegExp(
    r'(?<!\d)20\s*%|\bSC\b|\bSENIOR\b|\bSR\.?\s*CIT|\bPWD\b',
    caseSensitive: false,
  );

  /// 5% markers: the rate itself (not 15%, 25%, .5%) or BNPC wording.
  static final RegExp fivePercent = RegExp(
    r'(?<![\d.])5\s*%|\bBNPC\b',
    caseSensitive: false,
  );

  /// Official receipt / sales invoice number.
  static final RegExp receiptNumber = RegExp(
    r'\b(?:O\.?R\.?|S\.?I\.?|INVOICE|RECEIPT|TRANS(?:ACTION)?)\s*(?:NO\.?|NUMBER|#)\s*[:#.]?\s*([A-Z0-9][A-Z0-9-]{3,})',
    caseSensitive: false,
  );

  /// Item keywords used by the keyword category resolver.
  static final RegExp medicineKeywords = RegExp(
    r'\b(\d+\s*MG|\d+\s*ML|TAB(LET)?S?|CAP(SULE)?S?|SYR(UP)?|SUSP|AMOXI\w*|PARACETAMOL|IBUPROFEN|LOSARTAN|METFORMIN|AMLODIPINE|VITAMIN\w*|RX|GENERIC)\b',
    caseSensitive: false,
  );
  static final RegExp bnpcKeywords = RegExp(
    r'\b(RICE|BIGAS|SUGAR|ASUKAL|SALT|ASIN|COOKING\s+OIL|OIL|NOODLES?|SARDINES?|CORNED|MEAT\s+LOAF|EGGS?|MILK|COFFEE|BREAD|PANDESAL|FLOUR|SOY\s*SAUCE|VINEGAR|SUKA|TOYO|PATIS|CANDLES?|DETERGENT|SOAP|SABON)\b',
    caseSensitive: false,
  );
  static final RegExp foodKeywords = RegExp(
    r'\b(MEAL|COMBO|RICE\s+MEAL|CHICKEN|BURGER|FRIES|DRINKS?|SODA|PASTA|SPAGHETTI|DINE\s*-?\s*IN|TAKE\s*-?\s*OUT)\b',
    caseSensitive: false,
  );
}
