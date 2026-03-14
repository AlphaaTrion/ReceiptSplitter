enum Currency {
  USD('USD', '\$', 'US Dollar'),
  EUR('EUR', '\u20AC', 'Euro'),
  GBP('GBP', '\u00A3', 'British Pound'),
  CAD('CAD', 'C\$', 'Canadian Dollar'),
  AUD('AUD', 'A\$', 'Australian Dollar'),
  JPY('JPY', '\u00A5', 'Japanese Yen'),
  INR('INR', '\u20B9', 'Indian Rupee'),
  MXN('MXN', 'MX\$', 'Mexican Peso'),
  BRL('BRL', 'R\$', 'Brazilian Real'),
  KRW('KRW', '\u20A9', 'South Korean Won'),
  QAR('QAR', '\uFDFC', 'Qatari Riyal'),
  SAR('SAR', '\uFDFC', 'Saudi Riyal'),
  AED('AED', '\u062F.\u0625', 'UAE Dirham'),
  BHD('BHD', 'BD', 'Bahraini Dinar'),
  KWD('KWD', '\u062F.\u0643', 'Kuwaiti Dinar'),
  OMR('OMR', '\uFDFC', 'Omani Rial'),
  EGP('EGP', 'E\u00A3', 'Egyptian Pound'),
  TRY_('TRY', '\u20BA', 'Turkish Lira'),
  CHF('CHF', 'CHF', 'Swiss Franc'),
  SGD('SGD', 'S\$', 'Singapore Dollar'),
  NZD('NZD', 'NZ\$', 'New Zealand Dollar'),
  THB('THB', '\u0E3F', 'Thai Baht'),
  PHP('PHP', '\u20B1', 'Philippine Peso'),
  PKR('PKR', '\u20A8', 'Pakistani Rupee'),
  JOD('JOD', 'JD', 'Jordanian Dinar');

  final String code;
  final String symbol;
  final String displayName;

  const Currency(this.code, this.symbol, this.displayName);

  static Currency fromCode(String code) {
    return Currency.values.firstWhere(
      (c) => c.code == code,
      orElse: () => Currency.USD,
    );
  }
}
