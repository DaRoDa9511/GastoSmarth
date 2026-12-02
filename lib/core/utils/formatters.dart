import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Formato de dinero, fechas y meses en español (Colombia).
abstract final class Fmt {
  /// Locale para fechas (intl no trae datos de `es_CO`, `es` es equivalente).
  static const locale = 'es';

  static final _int = NumberFormat('#,##0', 'en_US');
  static final _dec = NumberFormat('#,##0.00', 'en_US');

  /// Separadores colombianos: miles con punto, decimales con coma.
  static String _co(String enUs) => enUs
      .replaceAll(',', '\u0000')
      .replaceAll('.', ',')
      .replaceAll('\u0000', '.');

  /// `12500` → `$ 12.500` (COP sin decimales; USD/EUR con 2).
  static String money(num amount, {String currency = 'COP'}) {
    final negative = amount < 0;
    final value = amount.abs();
    final body = currency == 'COP'
        ? _co(_int.format(value.round()))
        : _co(_dec.format(value));
    final symbol = switch (currency) {
      'USD' => 'US\$',
      'EUR' => '€',
      _ => '\$',
    };
    return '${negative ? '-' : ''}$symbol $body';
  }

  /// `12500` → `12.500`
  static String number(num value) => _co(_int.format(value.round()));

  /// Monto compacto para ejes de gráficas: `1.2 M`, `850 mil`.
  static String compact(num value) {
    if (value >= 1000000) {
      final m = value / 1000000;
      return '${m.toStringAsFixed(m >= 10 ? 0 : 1).replaceAll('.', ',')} M';
    }
    if (value >= 1000) return '${(value / 1000).round()} mil';
    return value.round().toString();
  }

  /// `Noviembre`
  static String monthName(DateTime d) =>
      _capitalize(DateFormat('MMMM', locale).format(d));

  /// `nov`
  static String monthShort(DateTime d) =>
      DateFormat('MMM', locale).format(d).replaceAll('.', '');

  /// `24 nov 2026`
  static String date(DateTime d) =>
      DateFormat('d MMM y', locale).format(d).replaceAll('.', '');

  /// `Martes 1 de diciembre`
  static String longDate(DateTime d) =>
      _capitalize(DateFormat("EEEE d 'de' MMMM", locale).format(d));

  /// `Hoy`, `Ayer` o `Lunes 24 de noviembre`.
  static String relativeDay(DateTime d, {DateTime? now}) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final diff = today.difference(DateUtils.dateOnly(d)).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return longDate(d);
  }

  /// `14:32`
  static String time(DateTime d) => DateFormat('HH:mm', locale).format(d);

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
