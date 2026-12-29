import '../../../core/mock/mock_seed.dart';
import 'expense.dart';

/// Contrato de gastos. La versión real usará la tabla `expenses`.
abstract interface class ExpenseRepository {
  Future<List<Expense>> fetchAll();
  Future<Expense> create(Expense expense);
  Future<Expense> update(Expense expense);
  Future<void> delete(String id);

  /// Borra la foto de un recibo que ya no pertenece a ningún gasto.
  Future<void> deleteReceipt(String path);
}

class MockExpenseRepository implements ExpenseRepository {
  final List<Expense> _items = MockSeed.expenses();

  static const _delay = Duration(milliseconds: 400);

  @override
  Future<List<Expense>> fetchAll() async {
    await Future<void>.delayed(_delay);
    return List.unmodifiable(_items);
  }

  @override
  Future<Expense> create(Expense expense) async {
    await Future<void>.delayed(_delay);
    _items.insert(0, expense);
    return expense;
  }

  @override
  Future<Expense> update(Expense expense) async {
    await Future<void>.delayed(_delay);
    final i = _items.indexWhere((e) => e.id == expense.id);
    if (i >= 0) _items[i] = expense;
    return expense;
  }

  @override
  Future<void> deleteReceipt(String path) async {}

  @override
  Future<void> delete(String id) async {
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _items.removeWhere((e) => e.id == id);
  }
}
