import '../../../core/utils/formatters.dart';
import '../../categories/data/category.dart';
import '../../dashboard/application/insights.dart';
import '../../expenses/data/expense.dart';

/// Contexto que recibe el asistente para responder.
class AssistantContext {
  const AssistantContext({
    required this.expenses,
    required this.categories,
    required this.currency,
    required this.now,
  });

  final List<Expense> expenses;
  final Map<String, Category> categories;
  final String currency;
  final DateTime now;
}

/// Contrato del asistente. La versión real llamará a la Edge Function
/// `assistant-chat`, que arma el contexto en el servidor y consulta la IA.
abstract interface class AssistantRepository {
  Future<String> reply(String message, AssistantContext context);
}

/// Asistente simulado: responde con reglas simples usando los datos locales.
/// Sirve para diseñar la conversación antes de conectar la IA real.
class MockAssistantRepository implements AssistantRepository {
  @override
  Future<String> reply(String message, AssistantContext ctx) async {
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    return answer(message, ctx);
  }

  /// Lógica pura (testeable).
  static String answer(String message, AssistantContext ctx) {
    final q = _normalize(message);
    String money(num v) => Fmt.money(v, currency: ctx.currency);

    final month = DateTime(ctx.now.year, ctx.now.month);
    final monthList = Insights.inMonth(ctx.expenses, month);
    final monthTotal = Insights.total(monthList);
    final monthName = Fmt.monthName(month).toLowerCase();

    if (ctx.expenses.isEmpty) {
      return 'Aún no tienes gastos registrados. Escanea un recibo o agrega '
          'uno manualmente y te ayudo a analizarlos.';
    }

    // ¿Pregunta por una categoría concreta?
    for (final cat in ctx.categories.values) {
      if (q.contains(_normalize(cat.name))) {
        final list = monthList.where((e) => e.categoryId == cat.id).toList();
        final total = Insights.total(list);
        if (list.isEmpty) {
          return 'En $monthName no tienes gastos en ${cat.name}.';
        }
        final share = monthTotal == 0 ? 0 : total / monthTotal * 100;
        return 'En $monthName llevas ${money(total)} en ${cat.name}, '
            'repartidos en ${list.length} '
            '${list.length == 1 ? 'gasto' : 'gastos'}. '
            'Es el ${share.toStringAsFixed(0)} % de lo que has gastado este mes.';
      }
    }

    if (q.contains('semana')) {
      final from = ctx.now.subtract(const Duration(days: 7));
      final list = ctx.expenses.where((e) => e.spentAt.isAfter(from)).toList();
      return 'En los últimos 7 días gastaste ${money(Insights.total(list))} '
          'en ${list.length} movimientos.';
    }

    if (q.contains('promedio') || q.contains('diario') || q.contains('al dia')) {
      final avg = Insights.dailyAverage(ctx.expenses, month, now: ctx.now);
      return 'Tu promedio este mes es de ${money(avg)} por día.';
    }

    if (q.contains('mas') ||
        q.contains('mayor') ||
        q.contains('donde') ||
        q.contains('categoria')) {
      final ranking = Insights.byCategory(monthList, ctx.categories);
      if (ranking.isEmpty) return 'Este mes todavía no tienes gastos.';
      final top = ranking.first;
      final second = ranking.length > 1 ? ranking[1] : null;
      return 'Donde más gastas en $monthName es '
          '${top.category?.name ?? 'Sin categoría'}: ${money(top.total)} '
          '(${(top.share * 100).toStringAsFixed(0)} %).'
          '${second == null ? '' : ' Le sigue ${second.category?.name ?? 'Sin categoría'} con ${money(second.total)}.'}';
    }

    if (q.contains('anterior') || q.contains('pasado') || q.contains('compar')) {
      final change =
          Insights.changeVsPrevious(ctx.expenses, month, now: ctx.now);
      if (change == null) return 'No tengo datos del mes anterior para comparar.';
      final pct = (change.abs() * 100).toStringAsFixed(0);
      return change >= 0
          ? 'A esta altura del mes vas $pct % por encima del mes pasado.'
          : 'Vas muy bien: llevas $pct % menos que el mes pasado a esta misma altura.';
    }

    if (q.contains('grande') || q.contains('caro') || q.contains('maximo')) {
      if (monthList.isEmpty) return 'Este mes todavía no tienes gastos.';
      final big = monthList.reduce((a, b) => a.amount >= b.amount ? a : b);
      return 'Tu gasto más grande de $monthName fue ${money(big.amount)} '
          'en ${big.title}, el ${Fmt.date(big.spentAt)}.';
    }

    if (q.contains('total') ||
        q.contains('cuanto') ||
        q.contains('mes') ||
        q.contains('gaste')) {
      return 'En $monthName llevas ${money(monthTotal)} en '
          '${monthList.length} gastos.';
    }

    return 'Puedo ayudarte con preguntas como:\n'
        '• ¿Cuánto gasté este mes?\n'
        '• ¿En qué categoría gasto más?\n'
        '• ¿Cuánto llevo en Comida?\n'
        '• ¿Cuál fue mi gasto más grande?\n'
        '• ¿Cómo voy comparado con el mes pasado?';
  }

  static String _normalize(String s) {
    const from = 'áéíóúüñ';
    const to = 'aeiouun';
    var out = s.toLowerCase();
    for (var i = 0; i < from.length; i++) {
      out = out.replaceAll(from[i], to[i]);
    }
    return out;
  }
}
