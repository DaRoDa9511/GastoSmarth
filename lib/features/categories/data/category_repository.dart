import '../../../core/mock/mock_seed.dart';
import 'category.dart';

/// Contrato de categorías. La versión real usará la tabla `categories`.
abstract interface class CategoryRepository {
  Future<List<Category>> fetchAll();
  Future<Category> create(Category category);
  Future<Category> update(Category category);
  Future<void> delete(String id);
}

class MockCategoryRepository implements CategoryRepository {
  final List<Category> _items = [...MockSeed.defaultCategories];

  static const _delay = Duration(milliseconds: 250);

  @override
  Future<List<Category>> fetchAll() async {
    await Future<void>.delayed(_delay);
    return List.unmodifiable(_items);
  }

  @override
  Future<Category> create(Category category) async {
    await Future<void>.delayed(_delay);
    _items.add(category);
    return category;
  }

  @override
  Future<Category> update(Category category) async {
    await Future<void>.delayed(_delay);
    final i = _items.indexWhere((c) => c.id == category.id);
    if (i >= 0) _items[i] = category;
    return category;
  }

  @override
  Future<void> delete(String id) async {
    await Future<void>.delayed(_delay);
    _items.removeWhere((c) => c.id == id);
  }
}
