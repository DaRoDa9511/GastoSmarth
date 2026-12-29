import 'package:flutter/services.dart';

import 'currencies.dart';

/// Formatea el monto mientras se escribe, con los separadores de la moneda:
/// COP `125000` → `125.000`; USD `1250.5` → `1,250.5`; EUR `12,50`.
///
/// En monedas con centavos se acepta tanto `.` como `,` como separador
/// decimal al escribirlo (depende del teclado del teléfono).
class AmountInputFormatter extends TextInputFormatter {
  AmountInputFormatter({String currency = 'COP'})
    : info = Currencies.of(currency);

  final CurrencyInfo info;

  static const _maxIntDigits = 12;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = format(newValue.text, oldValue.text);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  /// Lógica pura (testeable): texto escrito → texto formateado.
  String format(String typed, [String previous = '']) {
    final dec = info.decimal;
    String intDigits;
    String? decDigits;

    final justTypedSeparator =
        info.decimals > 0 &&
        typed.length == previous.length + 1 &&
        (typed.endsWith('.') || typed.endsWith(',')) &&
        !previous.contains(dec);

    if (justTypedSeparator) {
      intDigits = _digits(typed);
      decDigits = '';
    } else if (info.decimals > 0 && typed.contains(dec)) {
      final i = typed.indexOf(dec);
      intDigits = _digits(typed.substring(0, i));
      decDigits = _digits(typed.substring(i + 1));
      if (decDigits.length > info.decimals) {
        decDigits = decDigits.substring(0, info.decimals);
      }
    } else {
      intDigits = _digits(typed);
    }

    if (intDigits.isEmpty && decDigits == null) return '';
    intDigits = intDigits.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (intDigits.isEmpty) intDigits = '0';
    if (intDigits.length > _maxIntDigits) {
      intDigits = intDigits.substring(0, _maxIntDigits);
    }
    final grouped = _group(intDigits);
    return decDigits == null ? grouped : '$grouped$dec$decDigits';
  }

  String _group(String digits) {
    final out = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) out.write(info.thousands);
      out.write(digits[i]);
    }
    return out.toString();
  }

  static String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  /// Texto del campo → número. `1.250,5` (EUR) → 1250.5
  static double parse(String text, {String currency = 'COP'}) {
    final info = Currencies.of(currency);
    var intPart = text;
    var decPart = '';
    if (info.decimals > 0 && text.contains(info.decimal)) {
      final i = text.indexOf(info.decimal);
      intPart = text.substring(0, i);
      decPart = _digits(text.substring(i + 1));
    }
    final digits = _digits(intPart);
    if (digits.isEmpty && decPart.isEmpty) return 0;
    return double.parse(
      '${digits.isEmpty ? '0' : digits}.${decPart.isEmpty ? '0' : decPart}',
    );
  }

  /// Número → texto para editar. 12.5 (USD) → `12.50`; 12500 (COP) → `12.500`
  static String formatValue(num value, {String currency = 'COP'}) {
    final info = Currencies.of(currency);
    final f = AmountInputFormatter(currency: currency);
    final whole = value.truncate();
    final cents = info.decimals == 0
        ? 0
        : ((value - whole).abs() * 100).round();
    final grouped = f._group(
      (info.decimals == 0 ? value.round() : whole).toString(),
    );
    if (cents == 0) return grouped;
    return '$grouped${info.decimal}${cents.toString().padLeft(2, '0')}';
  }
}
