import '../../../core/supabase/db_tables.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../shared/widgets/receipt_image.dart';
import 'expense.dart';
import 'expense_repository.dart';

/// Gastos guardados en la tabla `expenses`.
///
/// `user_id` lo pone la base de datos (`default auth.uid()`) y las reglas
/// RLS impiden ver o tocar gastos de otro usuario.
class SupabaseExpenseRepository implements ExpenseRepository {
  static const _table = Db.expenses;

  @override
  Future<List<Expense>> fetchAll() async {
    final rows = await supabase
        .from(_table)
        .select()
        .order('spent_at', ascending: false)
        .order('created_at', ascending: false);
    return rows.map(Expense.fromJson).toList();
  }

  @override
  Future<Expense> create(Expense expense) async {
    final row = await supabase
        .from(_table)
        .insert(expense.toJson())
        .select()
        .single();
    return Expense.fromJson(row);
  }

  @override
  Future<Expense> update(Expense expense) async {
    final data = expense.toJson()..remove('id');
    final row = await supabase
        .from(_table)
        .update(data)
        .eq('id', expense.id)
        .select()
        .single();
    return Expense.fromJson(row);
  }

  @override
  Future<void> delete(String id) => supabase.from(_table).delete().eq('id', id);

  @override
  Future<void> deleteReceipt(String path) async {
    if (!ReceiptImage.isStoragePath(path)) return;
    await supabase.storage.from(Db.receiptsBucket).remove([path]);
  }
}
