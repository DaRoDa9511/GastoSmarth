import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/strings.dart';
import 'currencies.dart';

/// Formato de dinero, fechas y meses en el idioma de la app.
abstract final class Fmt {
  /// Idioma para fechas y meses: el de la app (`es` / `en`).
  static String get locale => S.current.lang;

  static bool get _en => locale == 'en';

  static final _int = NumberFormat('#,##0', 'en_US');
  static final _dec = NumberFormat('#,##0.00', 'en_US');

  /// Separadores colombianos: miles con punto, decimales con coma.
  static String _co(String enUs) => enUs
      .replaceAll(',', '\u0000')
      .replaceAll('.', ',')
      .replaceAll('\u0000', '.');

  /// `12500` → `$ 12.500` con el símbolo, los decimales y los separadores
  /// de cada moneda (ver [Currencies]).
  static String money(num amount, {String currency = 'COP'}) {
    final info = Currencies.of(currency);
    final negative = amount < 0;
    final value = amount.abs();
    final enUs = info.decimals == 0
        ? _int.format(value.round())
        : _dec.format(value);
    final body = enUs
        .replaceAll(',', '\u0000')
        .replaceAll('.', info.decimal)
        .replaceAll('\u0000', info.thousands);
    return '${negative ? '-' : ''}${info.symbol} $body';
  }

  /// `12500` → `12.500`
  static String number(num value) => _co(_int.format(value.round()));

  /// Monto compacto para ejes de gráficas: `1.2 M`, `850 mil`.
  static String compact(num value) {
    if (value >= 1000000) {
      final m = value / 1000000;
      final text = m.toStringAsFixed(m >= 10 ? 0 : 1);
      return '${_en ? text : text.replaceAll('.', ',')} M';
    }
    if (value >= 1000) {
      return '${(value / 1000).round()} ${S.current.thousandShort}';
    }
    return value.round().toString();
  }

  /// `Noviembre`
  static String monthName(DateTime d) =>
      _capitalize(DateFormat('MMMM', locale).format(d));

  /// `nov`
  static String monthShort(DateTime d) =>
      DateFormat('MMM', locale).format(d).replaceAll('.', '');

  /// `24 nov 2026`
  static String date(DateTime d) => DateFormat(
    _en ? 'MMM d, y' : 'd MMM y',
    locale,
  ).format(d).replaceAll('.', '');

  /// `Martes 1 de diciembre`
  static String longDate(DateTime d) => _capitalize(
    DateFormat(_en ? 'EEEE, MMMM d' : "EEEE d 'de' MMMM", locale).format(d),
  );

  /// `Hoy`, `Ayer` o `Lunes 24 de noviembre`.
  static String relativeDay(DateTime d, {DateTime? now}) {
    final today = DateUtils.dateOnly(now ?? DateTime.now());
    final diff = today.difference(DateUtils.dateOnly(d)).inDays;
    if (diff == 0) return S.current.today;
    if (diff == 1) return S.current.yesterday;
    return longDate(d);
  }

  /// `14:32`
  static String time(DateTime d) => DateFormat('HH:mm', locale).format(d);

  static String _capitalize(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}
