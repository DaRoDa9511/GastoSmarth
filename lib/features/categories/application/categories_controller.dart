import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/env.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../auth/application/auth_controller.dart';
import '../data/cached_category_repository.dart';
import '../data/category.dart';
import '../data/category_repository.dart';
import '../data/supabase_category_repository.dart';

final categoryRepositoryProvider = Provider<CategoryRepository>(
  (ref) => Env.useMockData
      ? MockCategoryRepository()
      : CachedCategoryRepository(
          SupabaseCategoryRepository(),
          userId: () => supabase.auth.currentUser?.id,
        ),
);

final categoriesControllerProvider =
    AsyncNotifierProvider<CategoriesController, List<Category>>(
      CategoriesController.new,
    );

class CategoriesController extends AsyncNotifier<List<Category>> {
  CategoryRepository get _repo => ref.read(categoryRepositoryProvider);

  @override
  Future<List<Category>> build() async {
    final user = ref.watch(authControllerProvider).value;
    if (user == null) return const [];
    return _repo.fetchAll();
  }

  Future<void> add({
    required String name,
    required String iconKey,
    required int colorValue,
  }) async {
    final created = await _repo.create(
      Category(
        id: const Uuid().v4(),
        name: name.trim(),
        iconKey: iconKey,
        colorValue: colorValue,
      ),
    );
    state = AsyncData([...?state.value, created]);
  }

  Future<void> edit(Category category) async {
    final updated = await _repo.update(category);
    state = AsyncData([
      for (final c in state.value ?? const <Category>[])
        c.id == updated.id ? updated : c,
    ]);
  }

  Future<void> remove(String id) async {
    await _repo.delete(id);
    state = AsyncData([
      for (final c in state.value ?? const <Category>[])
        if (c.id != id) c,
    ]);
  }
}

/// Acceso rápido a una categoría por id.
final categoriesByIdProvider = Provider<Map<String, Category>>((ref) {
  final list = ref.watch(categoriesControllerProvider).value ?? const [];
  return {for (final c in list) c.id: c};
});
