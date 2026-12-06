import '../../../core/supabase/db_tables.dart';
import '../../../core/supabase/supabase_client.dart';
import 'category.dart';
import 'category_repository.dart';

/// Categorías guardadas en la tabla `categories`.
///
/// Las 7 por defecto las crea la base de datos al registrarse el usuario.
class SupabaseCategoryRepository implements CategoryRepository {
  static const _table = Db.categories;

  @override
  Future<List<Category>> fetchAll() async {
    final rows = await supabase
        .from(_table)
        .select()
        .order('is_default', ascending: false)
        .order('created_at');
    return rows.map(Category.fromJson).toList();
  }

  @override
  Future<Category> create(Category category) async {
    final row = await supabase
        .from(_table)
        .insert(category.toJson())
        .select()
        .single();
    return Category.fromJson(row);
  }

  @override
  Future<Category> update(Category category) async {
    final data = category.toJson()..remove('id');
    final row = await supabase
        .from(_table)
        .update(data)
        .eq('id', category.id)
        .select()
        .single();
    return Category.fromJson(row);
  }

  @override
  Future<void> delete(String id) => supabase.from(_table).delete().eq('id', id);
}
