import 'package:flutter/foundation.dart' show debugPrint;

import '../../../core/local/local_db.dart';
import 'category.dart';
import 'category_repository.dart';

/// Categorías de Supabase con copia local en SQLite (ver
/// `CachedExpenseRepository`).
class CachedCategoryRepository implements CategoryRepository {
  CachedCategoryRepository(this._remote, {required this.userId});

  final CategoryRepository _remote;
  final String? Function() userId;

  @override
  Future<List<Category>> fetchAll() async {
    final uid = userId();
    try {
      final items = await _remote.fetchAll();
      if (uid != null) {
        await _quietly(() => LocalDb.replaceCategories(uid, items));
      }
      return items;
    } catch (_) {
      if (uid == null) rethrow;
      final cached = await _quietly(() => LocalDb.categories(uid));
      if (cached == null || cached.isEmpty) rethrow;
      return cached;
    }
  }

  @override
  Future<Category> create(Category category) => _sync(_remote.create(category));

  @override
  Future<Category> update(Category category) => _sync(_remote.update(category));

  @override
  Future<void> delete(String id) async {
    await _remote.delete(id);
    await _refresh();
  }

  Future<Category> _sync(Future<Category> op) async {
    final result = await op;
    await _refresh();
    return result;
  }

  /// Vuelve a copiar la lista completa (son pocas filas).
  Future<void> _refresh() async {
    final uid = userId();
    if (uid == null) return;
    await _quietly(() async {
      await LocalDb.replaceCategories(uid, await _remote.fetchAll());
    });
  }
}

Future<T?> _quietly<T>(Future<T> Function() run) async {
  try {
    return await run();
  } catch (e) {
    debugPrint('[LocalDb] $e');
    return null;
  }
}
