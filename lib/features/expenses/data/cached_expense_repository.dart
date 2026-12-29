import 'package:flutter/foundation.dart';

import '../../../core/local/local_db.dart';
import 'expense.dart';
import 'expense_repository.dart';

/// Gastos de la nube (Supabase) con copia local en SQLite.
///
/// - Al leer: pide a la nube y guarda la copia. Si no hay conexión, devuelve
///   la copia local y avisa con [onOffline].
/// - Al crear/editar/borrar: primero la nube (fuente de verdad) y luego la
///   copia local. Sin conexión estas acciones fallan con un mensaje claro.
class CachedExpenseRepository implements ExpenseRepository {
  CachedExpenseRepository(
    this._remote, {
    required this.userId,
    required this.onOffline,
  });

  final ExpenseRepository _remote;
  final String? Function() userId;
  final void Function(bool offline) onOffline;

  @override
  Future<List<Expense>> fetchAll() async {
    final uid = userId();
    try {
      final items = await _remote.fetchAll();
      onOffline(false);
      if (uid != null) {
        await _quietly(() => LocalDb.replaceExpenses(uid, items));
      }
      return items;
    } catch (e) {
      if (uid == null) rethrow;
      final cached = await _quietly(() => LocalDb.expenses(uid));
      if (cached == null || cached.isEmpty) rethrow;
      onOffline(true);
      return cached;
    }
  }

  @override
  Future<Expense> create(Expense expense) async {
    final created = await _remote.create(expense);
    await _save(created);
    return created;
  }

  @override
  Future<Expense> update(Expense expense) async {
    final updated = await _remote.update(expense);
    await _save(updated);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    await _remote.delete(id);
    await _quietly(() => LocalDb.deleteExpense(id));
  }

  @override
  Future<void> deleteReceipt(String path) => _remote.deleteReceipt(path);

  Future<void> _save(Expense e) async {
    final uid = userId();
    if (uid != null) await _quietly(() => LocalDb.saveExpense(uid, e));
  }
}

/// La copia local nunca debe romper la app: si falla, se sigue sin ella.
Future<T?> _quietly<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    debugPrint('[LocalDb] $e');
    return null;
  }
}
