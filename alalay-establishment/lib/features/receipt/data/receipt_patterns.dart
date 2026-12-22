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

  /// The purchase amount before discounts: subtotal, gross or total sales
  /// (BIR's "Total Sales (VAT Inclusive)").
  static final List<RegExp> grossKeywords = [
    RegExp(r'\bSUB\s*-?\s*TOTAL\b', caseSensitive: false),
    RegExp(r'\bTOTAL\s+SALES\b', caseSensitive: false),
    RegExp(r'\bGROSS\s+(AMOUNT|SALES|TOTAL)\b', caseSensitive: false),
  ];

  /// Lines that look like a gross amount but are not.
  static final RegExp grossExclusions = RegExp(
    r'VATABLE|VAT\s*-?\s*EXEMPT|EXEMPT|ZERO\s*-?\s*RATED|NET\s+OF\s+VAT|\bLESS\b|DISC',
    caseSensitive: false,
  );

  /// Final amount the customer pays, best match first. A plain TOTAL printed
  /// before any discount line is read as the purchase amount instead.
  static final List<RegExp> totalKeywords = [
    RegExp(r'\b(TOTAL\s+)?AMOUNT\s+DUE\b', caseSensitive: false),
    RegExp(r'\bTOTAL\s+DUE\b', caseSensitive: false),
    RegExp(r'\bGRAND\s+TOTAL\b', caseSensitive: false),
    RegExp(r'\bNET\s+(TOTAL|AMOUNT)\b', caseSensitive: false),
    RegExp(r'\bTOTAL\b', caseSensitive: false),
  ];

  /// Index of the plain TOTAL keyword in [totalKeywords].
  static int get plainTotal => totalKeywords.length - 1;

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

  /// Rows that are not items (totals, payment, tax, store and machine
  /// details). The category resolver skips them.
  static final RegExp metaRow = RegExp(
    r'\b(SUB\s*-?\s*TOTAL|TOTAL|AMOUNT\s+DUE|CHANGE|CASH|TENDER(ED)?|PAYMENT|GCASH|CARD|VAT(ABLE)?|EXEMPT|ZERO\s*-?\s*RATED|TIN|MIN|S/?N|PTU|PERMIT|ACCRED\w*|SERIAL|INVOICE|RECEIPT|CASHIER|THANK|ITEMS?\s+SOLD|SIGNATURE)\b',
    caseSensitive: false,
  );

  // ---------------------------------------------------------------------------
  // Item keywords for the category resolver. Generic names only.
  // ---------------------------------------------------------------------------

  /// Medicine: dose units, dosage forms and common generic names.
  static final RegExp medicineKeywords = RegExp(
    r'(\d+\s*(MG|MCG|ML|IU)\b)|\b('
    r'TAB(LET)?S?|CAP(SULE)?S?|SYR(UP)?|SUSP(ENSION)?|DROPS|OINT(MENT)?|'
    r'INHALER|NEBULES?|AMPULES?|VIALS?|LOZENGES?|'
    r'PARACETAMOL|IBUPROFEN|MEFENAMIC|AMOXI\w*|CO-?AMOXICLAV|CEFALEXIN|'
    r'CEPHALEXIN|AZITHROMYCIN|CLARITHROMYCIN|LOSARTAN|AMLODIPINE|METFORMIN|'
    r'GLICLAZIDE|ATORVASTATIN|SIMVASTATIN|ROSUVASTATIN|METOPROLOL|'
    r'CARVEDILOL|CLOPIDOGREL|ASPIRIN|OMEPRAZOLE|LOPERAMIDE|CETIRIZINE|'
    r'LORATADINE|SALBUTAMOL|AMBROXOL|CARBOCISTEINE|INSULIN|'
    r'(MULTI)?VITAMINS?|ASCORBIC|FERROUS|RX|GENERIC|MEDICINES?|GAMOT'
    r')\b',
    caseSensitive: false,
  );

  /// Basic necessities and prime commodities (DTI list), in English and
  /// Filipino. Rice served in a meal is food, not BNPC.
  static final RegExp bnpcKeywords = RegExp(
    r'\b('
    r'(?<!(EXTRA|FRIED|PLAIN|GARLIC)\s)RICE(?!\s+MEAL)|BIGAS|CORN|MAIS|'
    r'BREAD|TINAPAY|PANDESAL|SUGAR|ASUKAL|SALT|ASIN|COOKING\s+OIL|MANTIKA|'
    r'OIL|NOODLES?|CANTON|SARDINES?|TUNA|CORNED|MEAT\s*LOAF|EGGS?|ITLOG|'
    r'MILK|GATAS|EVAP(ORATED|ORADA)?|CONDENSADA|CONDENSED|COFFEE|KAPE|'
    r'FLOUR|HARINA|SOY\s*SAUCE|VINEGAR|SUKA|TOYO|PATIS|CANDLES?|KANDILA|'
    r'DETERGENT|SOAP|SABON|BOTTLED\s+WATER|CHARCOAL|ULING|KEROSENE|GAAS'
    r')\b',
    caseSensitive: false,
  );

  /// Prepared food (restaurants).
  static final RegExp foodKeywords = RegExp(
    r'\b('
    r'MEALS?|COMBO|RICE\s+MEAL|\w*SILOG|CHICKEN|BURGER|FRIES|SPAGHETTI|'
    r'PASTA|PIZZA|SANDWICH|SOUP|DESSERT|SUNDAE|DRINKS?|SODA|ICED\s+TEA|'
    r'JUICE|EXTRA\s+RICE|PLAIN\s+RICE|PLATTER|BUCKET|DINE\s*-?\s*IN|'
    r'TAKE\s*-?\s*OUT'
    r')\b',
    caseSensitive: false,
  );
}
