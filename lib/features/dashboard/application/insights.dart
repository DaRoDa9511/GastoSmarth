import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../categories/application/categories_controller.dart';
import '../../categories/data/category.dart';
import '../../expenses/application/expenses_controller.dart';
import '../../expenses/data/expense.dart';

class CategoryTotal {
  const CategoryTotal(this.category, this.total, this.share, this.count);
  final Category? category;
  final double total;

  /// Porcentaje del total del mes (0–1).
  final double share;
  final int count;
}

class MonthTotal {
  const MonthTotal(this.month, this.total);
  final DateTime month;
  final double total;
}

/// Cálculos puros sobre listas de gastos (se usan en el panel y el asistente).
abstract final class Insights {
  static double total(Iterable<Expense> list) =>
      list.fold(0, (sum, e) => sum + e.amount);

  static List<Expense> inMonth(Iterable<Expense> list, DateTime month) => [
        for (final e in list)
          if (e.spentAt.year == month.year && e.spentAt.month == month.month) e,
      ];

  static List<CategoryTotal> byCategory(
    List<Expense> list,
    Map<String, Category> categories,
  ) {
    final sums = <String?, double>{};
    final counts = <String?, int>{};
    for (final e in list) {
      sums[e.categoryId] = (sums[e.categoryId] ?? 0) + e.amount;
      counts[e.categoryId] = (counts[e.categoryId] ?? 0) + 1;
    }
    final all = total(list);
    final result = [
      for (final entry in sums.entries)
        CategoryTotal(
          categories[entry.key],
          entry.value,
          all == 0 ? 0 : entry.value / all,
          counts[entry.key] ?? 0,
        ),
    ]..sort((a, b) => b.total.compareTo(a.total));
    return result;
  }

  /// Totales de los últimos [count] meses terminando en [end] (incluido).
  static List<MonthTotal> lastMonths(
    List<Expense> list,
    DateTime end, {
    int count = 6,
  }) =>
      [
        for (var i = count - 1; i >= 0; i--)
          () {
            final m = DateTime(end.year, end.month - i);
            return MonthTotal(m, total(inMonth(list, m)));
          }(),
      ];

  /// Variación porcentual respecto al mes anterior (null si no hay base).
  ///
  /// Si [month] es el mes en curso, compara contra el mismo tramo del mes
  /// anterior (ej. 1–2 dic vs 1–2 nov) para no comparar 2 días contra 30.
  static double? changeVsPrevious(
    List<Expense> list,
    DateTime month, {
    DateTime? now,
  }) {
    final today = now ?? DateTime.now();
    final isCurrent = today.year == month.year && today.month == month.month;
    final prevMonth = DateTime(month.year, month.month - 1);
    final current = total(inMonth(list, month));
    final prevList = inMonth(list, prevMonth);
    final prev = total(
      isCurrent ? prevList.where((e) => e.spentAt.day <= today.day) : prevList,
    );
    if (prev == 0) return null;
    return (current - prev) / prev;
  }

  /// Promedio diario del mes (si es el mes actual, hasta hoy).
  static double dailyAverage(List<Expense> list, DateTime month, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final isCurrent = today.year == month.year && today.month == month.month;
    final days = isCurrent
        ? today.day
        : DateTime(month.year, month.month + 1, 0).day;
    return days == 0 ? 0 : total(inMonth(list, month)) / days;
  }
}

/// Resumen del mes seleccionado, listo para el panel.
class MonthSummary {
  const MonthSummary({
    required this.month,
    required this.total,
    required this.count,
    required this.change,
    required this.dailyAverage,
    required this.byCategory,
    required this.history,
  });

  final DateTime month;
  final double total;
  final int count;
  final double? change;
  final double dailyAverage;
  final List<CategoryTotal> byCategory;
  final List<MonthTotal> history;
}

final monthSummaryProvider = Provider<MonthSummary>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final all = ref.watch(expensesControllerProvider).value ?? const <Expense>[];
  final cats = ref.watch(categoriesByIdProvider);
  final inMonth = Insights.inMonth(all, month);
  return MonthSummary(
    month: month,
    total: Insights.total(inMonth),
    count: inMonth.length,
    change: Insights.changeVsPrevious(all, month),
    dailyAverage: Insights.dailyAverage(all, month),
    byCategory: Insights.byCategory(inMonth, cats),
    history: Insights.lastMonths(all, month),
  );
});
