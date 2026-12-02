import 'package:flutter_test/flutter_test.dart';
import 'package:gastosmart/core/mock/mock_seed.dart';
import 'package:gastosmart/core/utils/amount_input_formatter.dart';
import 'package:gastosmart/core/utils/formatters.dart';
import 'package:gastosmart/features/assistant/data/assistant_repository.dart';
import 'package:gastosmart/features/dashboard/application/insights.dart';
import 'package:gastosmart/features/expenses/data/expense.dart';
import 'package:intl/date_symbol_data_local.dart';

Expense _e(String id, double amount, DateTime d, String cat) =>
    Expense(id: id, amount: amount, spentAt: d, categoryId: cat, merchant: 'M$id');

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('Fmt', () {
    test('formatea pesos colombianos', () {
      expect(Fmt.money(12500), r'$ 12.500');
      expect(Fmt.money(1250000.4), r'$ 1.250.000');
      expect(Fmt.money(0), r'$ 0');
      expect(Fmt.money(9.5, currency: 'USD'), r'US$ 9,50');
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
      expect(AmountInputFormatter.format(125000), '125.000');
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
      expect(Insights.changeVsPrevious(list, DateTime(2026, 11), now: later), isNull);
    });

    test('variación del mes en curso compara el mismo tramo', () {
      final data = [
        ...list,
        _e('4', 20000, DateTime(2026, 11, 1), 'cat-food'),
      ];
      // 1–2 dic (40.000) vs 1–2 nov (20.000): el gasto del 15 nov no cuenta.
      expect(
        Insights.changeVsPrevious(data, DateTime(2026, 12), now: DateTime(2026, 12, 2)),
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
}
