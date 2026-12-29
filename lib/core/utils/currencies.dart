/// Monedas que el usuario puede elegir en su perfil.
///
/// Cambiar la moneda solo cambia cómo se muestran los montos; no convierte
/// los valores guardados.
class CurrencyInfo {
  const CurrencyInfo({
    required this.code,
    required this.name,
    required this.country,
    required this.symbol,
    this.decimals = 2,
    this.thousands = '.',
    this.decimal = ',',
  });

  final String code;
  final String name;
  final String country;
  final String symbol;

  /// Decimales que se muestran (0 para monedas sin centavos de uso común).
  final int decimals;
  final String thousands;
  final String decimal;
}

abstract final class Currencies {
  /// Primero las de Latinoamérica (por nombre del país), luego USD y EUR.
  static const all = <CurrencyInfo>[
    CurrencyInfo(
      code: 'ARS',
      name: 'Peso argentino',
      country: 'Argentina',
      symbol: r'$',
    ),
    CurrencyInfo(
      code: 'BOB',
      name: 'Boliviano',
      country: 'Bolivia',
      symbol: 'Bs',
    ),
    CurrencyInfo(
      code: 'BRL',
      name: 'Real brasileño',
      country: 'Brasil',
      symbol: r'R$',
    ),
    CurrencyInfo(
      code: 'CLP',
      name: 'Peso chileno',
      country: 'Chile',
      symbol: r'$',
      decimals: 0,
    ),
    CurrencyInfo(
      code: 'COP',
      name: 'Peso colombiano',
      country: 'Colombia',
      symbol: r'$',
      decimals: 0,
    ),
    CurrencyInfo(
      code: 'CRC',
      name: 'Colón costarricense',
      country: 'Costa Rica',
      symbol: '₡',
      decimals: 0,
    ),
    CurrencyInfo(
      code: 'CUP',
      name: 'Peso cubano',
      country: 'Cuba',
      symbol: r'$',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'DOP',
      name: 'Peso dominicano',
      country: 'República Dominicana',
      symbol: r'RD$',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'GTQ',
      name: 'Quetzal',
      country: 'Guatemala',
      symbol: 'Q',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'HNL',
      name: 'Lempira',
      country: 'Honduras',
      symbol: 'L',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'MXN',
      name: 'Peso mexicano',
      country: 'México',
      symbol: r'$',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'NIO',
      name: 'Córdoba',
      country: 'Nicaragua',
      symbol: r'C$',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'PAB',
      name: 'Balboa',
      country: 'Panamá',
      symbol: 'B/.',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'PEN',
      name: 'Sol',
      country: 'Perú',
      symbol: 'S/',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'PYG',
      name: 'Guaraní',
      country: 'Paraguay',
      symbol: '₲',
      decimals: 0,
    ),
    CurrencyInfo(
      code: 'UYU',
      name: 'Peso uruguayo',
      country: 'Uruguay',
      symbol: r'$U',
    ),
    CurrencyInfo(
      code: 'VES',
      name: 'Bolívar',
      country: 'Venezuela',
      symbol: 'Bs.',
    ),
    CurrencyInfo(
      code: 'USD',
      name: 'Dólar estadounidense',
      country: 'Estados Unidos',
      symbol: r'US$',
      thousands: ',',
      decimal: '.',
    ),
    CurrencyInfo(
      code: 'EUR',
      name: 'Euro',
      country: 'Unión Europea',
      symbol: '€',
    ),
  ];

  static final _byCode = {for (final c in all) c.code: c};

  /// Datos de la moneda; si el código no existe, se usa COP.
  static CurrencyInfo of(String code) => _byCode[code] ?? _byCode['COP']!;
}
