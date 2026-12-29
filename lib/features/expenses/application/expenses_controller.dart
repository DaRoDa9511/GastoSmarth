import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/env.dart';
import '../../../core/local/local_db.dart';
import '../../../core/local/offline.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../auth/application/auth_controller.dart';
import '../data/cached_expense_repository.dart';
import '../data/expense.dart';
import '../data/expense_repository.dart';
import '../data/supabase_expense_repository.dart';

final expenseRepositoryProvider = Provider<ExpenseRepository>(
  (ref) => Env.useMockData
      ? MockExpenseRepository()
      : CachedExpenseRepository(
          SupabaseExpenseRepository(),
          userId: () => supabase.auth.currentUser?.id,
          onOffline: (offline) => Future.microtask(
            () => ref.read(offlineProvider.notifier).set(offline),
          ),
        ),
);

/// Comercios más usados, calculados con SQL sobre la base local.
final frequentMerchantsProvider = FutureProvider<List<String>>((ref) async {
  ref.watch(expensesControllerProvider);
  final user = ref.watch(authControllerProvider).value;
  if (user == null || Env.useMockData) return const [];
  try {
    return await LocalDb.frequentMerchants(user.id);
  } catch (_) {
    return const [];
  }
});

/// Todos los gastos del usuario, del más reciente al más antiguo.
final expensesControllerProvider =
    AsyncNotifierProvider<ExpensesController, List<Expense>>(
      ExpensesController.new,
    );

class ExpensesController extends AsyncNotifier<List<Expense>> {
  ExpenseRepository get _repo => ref.read(expenseRepositoryProvider);

  @override
  Future<List<Expense>> build() async {
    final user = ref.watch(authControllerProvider).value;
    if (user == null) return const [];
    return _repo.fetchAll();
  }

  List<Expense> get _current => state.value ?? const [];

  Future<void> add(Expense expense) async {
    final created = await _repo.create(expense);
    state = AsyncData(_sorted([created, ..._current]));
  }

  Future<void> edit(Expense expense) async {
    final updated = await _repo.update(expense);
    state = AsyncData(
      _sorted([for (final e in _current) e.id == updated.id ? updated : e]),
    );
  }

  /// Elimina y devuelve el gasto (para poder deshacer).
  Future<Expense?> remove(String id) async {
    final before = _current;
    final removed = before.where((e) => e.id == id).firstOrNull;
    state = AsyncData([
      for (final e in before)
        if (e.id != id) e,
    ]);
    try {
      await _repo.delete(id);
    } catch (_) {
      // Si la base de datos falla, el gasto vuelve a la lista.
      state = AsyncData(before);
      rethrow;
    }
    return removed;
  }

  Future<void> restore(Expense expense) => add(expense);

  /// Borra la foto de un gasto eliminado (cuando ya no se puede deshacer).
  Future<void> purgeReceipt(Expense expense) async {
    final path = expense.receiptPath;
    if (path == null) return;
    try {
      await _repo.deleteReceipt(path);
    } catch (_) {
      // Una foto huérfana no afecta al usuario.
    }
  }

  List<Expense> _sorted(List<Expense> list) =>
      list..sort((a, b) => b.spentAt.compareTo(a.spentAt));
}

/// Mes seleccionado en el panel y en la lista de gastos.
final selectedMonthProvider = NotifierProvider<SelectedMonth, DateTime>(
  SelectedMonth.new,
);

class SelectedMonth extends Notifier<DateTime> {
  @override
  DateTime build() {
    final now = DateTime.now();
    return DateTime(now.year, now.month);
  }

  void set(DateTime month) => state = DateTime(month.year, month.month);
}

/// Gastos del mes seleccionado.
final monthExpensesProvider = Provider<List<Expense>>((ref) {
  final month = ref.watch(selectedMonthProvider);
  final all = ref.watch(expensesControllerProvider).value ?? const [];
  return [
    for (final e in all)
      if (e.spentAt.year == month.year && e.spentAt.month == month.month) e,
  ];
});

/// Busca un gasto por id.
final expenseByIdProvider = Provider.family<Expense?, String>((ref, id) {
  final all = ref.watch(expensesControllerProvider).value ?? const [];
  return all.where((e) => e.id == id).firstOrNull;
});
