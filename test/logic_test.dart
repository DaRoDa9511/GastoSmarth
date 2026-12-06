import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gastosmart/core/mock/mock_seed.dart';
import 'package:gastosmart/core/l10n/strings.dart';
import 'package:gastosmart/core/utils/amount_input_formatter.dart';
import 'package:gastosmart/core/utils/currencies.dart';
import 'package:gastosmart/core/utils/errors.dart';
import 'package:gastosmart/core/utils/formatters.dart';
import 'package:gastosmart/features/assistant/data/assistant_repository.dart';
import 'package:gastosmart/features/assistant/data/chat_message.dart';
import 'package:gastosmart/features/dashboard/application/insights.dart';
import 'package:gastosmart/features/expenses/application/statement.dart';
import 'package:gastosmart/features/expenses/data/expense.dart';
import 'package:gastosmart/features/scan/data/scan_repository.dart';
import 'package:gastosmart/shared/widgets/receipt_image.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show PostgrestException;

Expense _e(String id, double amount, DateTime d, String cat) => Expense(
  id: id,
  amount: amount,
  spentAt: d,
  categoryId: cat,
  merchant: 'M$id',
);

void main() {
  // Los textos esperados están en español.
  setUpAll(() => S.current = const S('es'));

  setUpAll(() => initializeDateFormatting('es'));

  group('Fmt', () {
    test('formatea pesos colombianos', () {
      expect(Fmt.money(12500), r'$ 12.500');
      expect(Fmt.money(1250000.4), r'$ 1.250.000');
      expect(Fmt.money(0), r'$ 0');
      expect(Fmt.money(9.5, currency: 'USD'), r'US$ 9.50');
      expect(Fmt.money(1234.5, currency: 'MXN'), r'$ 1,234.50');
      expect(Fmt.money(1234.5, currency: 'BOB'), 'Bs 1.234,50');
      expect(Fmt.money(1234.5, currency: 'CLP'), r'$ 1.235');
      expect(Fmt.money(80, currency: 'PEN'), 'S/ 80.00');
      expect(Fmt.money(5, currency: 'XXX'), r'$ 5');
    });

    test('montos compactos', () {
      expect(Fmt.compact(850000), '850 mil');
      expect(Fmt.compact(1250000), '1,3 M');
    });

    test('días relativos', () {
      final now = DateTime(2026, 12, 2, 10);
      expect(Fmt.relativeDay(DateTime(2026, 12, 2, 8), now: now), 'Hoy');
      expect(Fmt.relativeDay(DateTime(2026, 12, 1, 23), now: now), 'Ayer');
    });
  });

  group('AmountInputFormatter', () {
    test('parse y format', () {
      expect(AmountInputFormatter.parse('125.000'), 125000);
      expect(AmountInputFormatter.parse(''), 0);
      expect(AmountInputFormatter.formatValue(125000), '125.000');
    });

    test('respeta la moneda: centavos y separadores', () {
      final usd = AmountInputFormatter(currency: 'USD');
      expect(Currencies.of('USD').decimals, greaterThan(0));
      final d = Currencies.of('USD').decimal;
      final t = Currencies.of('USD').thousands;
      // Escribir 1250 y luego el separador decimal (sirve '.' o ',').
      expect(usd.format('1250'), '1${t}250');
      expect(usd.format('1${t}250.', '1${t}250'), '1${t}250$d');
      expect(usd.format('1${t}250,', '1${t}250'), '1${t}250$d');
      expect(usd.format('1${t}250${d}505'), '1${t}250${d}50');
      expect(
        AmountInputFormatter.parse('1${t}250${d}5', currency: 'USD'),
        1250.5,
      );
      expect(
        AmountInputFormatter.formatValue(12.5, currency: 'USD'),
        '12${d}50',
      );
      // COP no tiene centavos: el punto es de miles.
      final cop = AmountInputFormatter();
      expect(cop.format('125000.'), '125.000');
      expect(AmountInputFormatter.parse('125.000'), 125000);
    });
  });

  group('Insights', () {
    final cats = {for (final c in MockSeed.defaultCategories) c.id: c};
    final list = [
      _e('1', 30000, DateTime(2026, 12, 1), 'cat-food'),
      _e('2', 10000, DateTime(2026, 12, 2), 'cat-transport'),
      _e('3', 20000, DateTime(2026, 11, 15), 'cat-food'),
    ];

    test('total del mes y por categoría', () {
      final dec = Insights.inMonth(list, DateTime(2026, 12));
      expect(Insights.total(dec), 40000);
      final by = Insights.byCategory(dec, cats);
      expect(by.first.category?.name, 'Comida');
      expect(by.first.share, closeTo(0.75, 0.001));
    });

    test('variación vs mes anterior (mes cerrado)', () {
      final later = DateTime(2027, 2, 1);
      expect(
        Insights.changeVsPrevious(list, DateTime(2026, 12), now: later),
        closeTo(1.0, 0.001),
      );
      expect(
        Insights.changeVsPrevious(list, DateTime(2026, 11), now: later),
        isNull,
      );
    });

    test('variación del mes en curso compara el mismo tramo', () {
      final data = [...list, _e('4', 20000, DateTime(2026, 11, 1), 'cat-food')];
      // 1–2 dic (40.000) vs 1–2 nov (20.000): el gasto del 15 nov no cuenta.
      expect(
        Insights.changeVsPrevious(
          data,
          DateTime(2026, 12),
          now: DateTime(2026, 12, 2),
        ),
        closeTo(1.0, 0.001),
      );
    });

    test('últimos meses en orden', () {
      final h = Insights.lastMonths(list, DateTime(2026, 12), count: 3);
      expect(h.map((m) => m.month.month), [10, 11, 12]);
      expect(h.last.total, 40000);
    });
  });

  group('Asistente simulado', () {
    final ctx = AssistantContext(
      expenses: [
        _e('1', 30000, DateTime(2026, 12, 1), 'cat-food'),
        _e('2', 90000, DateTime(2026, 12, 2), 'cat-home'),
      ],
      categories: {for (final c in MockSeed.defaultCategories) c.id: c},
      currency: 'COP',
      now: DateTime(2026, 12, 2, 12),
    );

    test('responde el total del mes', () {
      expect(
        MockAssistantRepository.answer('¿Cuánto gasté este mes?', ctx),
        contains(r'$ 120.000'),
      );
    });

    test('responde por categoría', () {
      expect(
        MockAssistantRepository.answer('cuanto llevo en comida', ctx),
        contains(r'$ 30.000'),
      );
    });

    test('identifica la categoría principal', () {
      expect(
        MockAssistantRepository.answer('¿En qué gasto más?', ctx),
        contains('Hogar'),
      );
    });
  });

  test('los datos de ejemplo cubren 6 meses', () {
    final data = MockSeed.expenses(now: DateTime(2026, 12, 2));
    expect(data, isNotEmpty);
    expect(data.last.spentAt.isBefore(DateTime(2026, 7, 1)), isTrue);
  });

  test('el gasto conserva fecha y hora al ir y volver de la base', () {
    final e = Expense(
      id: 'x',
      amount: 5000,
      spentAt: DateTime(2026, 12, 4, 21, 35),
      categoryId: null,
    );
    final back = Expense.fromJson({...e.toJson(), 'origin': 'manual'});
    expect(back.spentAt, DateTime(2026, 12, 4, 21, 35));
    expect(
      Expense.fromJson({...e.toJson(), 'spent_at': '2026-12-04'}).spentAt,
      DateTime(2026, 12, 4),
    );
  });

  test('errores de Supabase se traducen', () {
    expect(
      friendlyError(
        const PostgrestException(message: 'dup', code: '23505'),
        duplicate: 'Repetida',
      ),
      'Repetida',
    );
    expect(
      friendlyError(Exception('Failed host lookup')),
      contains('Sin conexión'),
    );
    expect(friendlyError(Exception('otra cosa')), contains('Intenta de nuevo'));
  });

  test('escaneo: tipo de imagen y fecha del recibo', () {
    expect(SupabaseScanRepository.imageType('image/png', 'x'), (
      'png',
      'image/png',
    ));
    expect(SupabaseScanRepository.imageType(null, 'foto.WEBP'), (
      'webp',
      'image/webp',
    ));
    expect(SupabaseScanRepository.imageType(null, 'blob'), (
      'jpg',
      'image/jpeg',
    ));

    final now = DateTime(2026, 12, 6, 15);
    expect(
      SupabaseScanRepository.parseReceiptDate('2026-12-01', now: now),
      DateTime(2026, 12, 1),
    );
    expect(
      SupabaseScanRepository.parseReceiptDate('2026-12-07', now: now),
      isNull,
    );
    expect(SupabaseScanRepository.parseReceiptDate('basura', now: now), isNull);
    expect(SupabaseScanRepository.parseReceiptDate(null, now: now), isNull);
  });

  test('foto: distingue ruta de Storage de archivos locales', () {
    expect(ReceiptImage.isStoragePath('8f1c/abc.jpg'), isTrue);
    expect(ReceiptImage.isStoragePath('blob:http://localhost/123'), isFalse);
    expect(ReceiptImage.isStoragePath('/data/user/0/cache/a.jpg'), isFalse);
    expect(ReceiptImage.isStoragePath(r'C:otos.jpg'), isFalse);
  });

  test(
    'asistente: pregunta antes que respuesta cuando tienen la misma hora',
    () {
      final t = DateTime(2026, 12, 6, 12);
      ChatMessage m(String id, ChatRole r, DateTime at) =>
          ChatMessage(id: id, role: r, content: id, createdAt: at);
      final sorted = SupabaseAssistantRepository.sortHistory([
        m('r2', ChatRole.assistant, t.add(const Duration(minutes: 5))),
        m('p2', ChatRole.user, t.add(const Duration(minutes: 5))),
        m('r1', ChatRole.assistant, t),
        m('p1', ChatRole.user, t),
      ]);
      expect(sorted.map((e) => e.id), ['p1', 'r1', 'p2', 'r2']);
    },
  );
  group('extracto', () {
    final cats = {for (final c in MockSeed.defaultCategories) c.id: c};
    final food = MockSeed.defaultCategories.first;
    Statement build(String currency) => Statement(
      expenses: [
        Expense(
          id: '2',
          amount: 12.5,
          spentAt: DateTime(2026, 12, 3, 9, 5),
          categoryId: food.id,
          merchant: 'Café; "El Sol"',
        ),
        Expense(
          id: '1',
          amount: 61750,
          spentAt: DateTime(2026, 12, 1, 13, 10),
          categoryId: food.id,
          merchant: '=Mercado',
          note: 'semanal',
        ),
      ],
      categories: cats,
      month: DateTime(2026, 12),
      currency: currency,
    );

    test('CSV: BOM, orden por fecha, comillas y montos', () {
      final bytes = build('COP').toCsv();
      expect(bytes.sublist(0, 3), [0xEF, 0xBB, 0xBF]);
      final lines = utf8.decode(bytes.sublist(3)).trim().split('\r\n');
      expect(lines.first, startsWith('Fecha;Hora;Comercio;Categoría'));
      expect(
        lines[1],
        startsWith("2026-12-01;13:10;'=Mercado;${food.name};semanal;61750;COP"),
      );
      expect(lines[2], contains('"Café; ""El Sol"""'));
      expect(lines[2], contains(';12,50;'));
      expect(build('COP').fileName, 'gastosmart-extracto-2026-12');
    });

    test('PDF: se genera y evita símbolos que la fuente no tiene', () async {
      final pdf = await build('COP').toPdf();
      expect(String.fromCharCodes(pdf.sublist(0, 4)), '%PDF');
      expect(Statement.pdfMoney(12500, 'CRC'), startsWith('CRC '));
      expect(Statement.pdfMoney(12500, 'BOB'), startsWith('Bs '));
    });
  });

  test('asistente: quita marcas de Markdown de la respuesta', () {
    expect(
      SupabaseAssistantRepository.plainText(
        '## Resumen\n**Comida**: \$ 9.500\n* Café',
      ),
      'Resumen\nComida: \$ 9.500\n- Café',
    );
  });
}
