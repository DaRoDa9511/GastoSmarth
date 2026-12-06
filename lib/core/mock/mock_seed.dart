import 'dart:math';

import '../../features/categories/data/category.dart';
import '../../features/expenses/data/expense.dart';

/// Datos de ejemplo para trabajar la interfaz sin base de datos.
/// Se reemplazan por Supabase cuando exista la conexión (ver `Env.useMockData`).
abstract final class MockSeed {
  static const defaultCategories = <Category>[
    Category(
      id: 'cat-food',
      name: 'Comida',
      iconKey: 'food',
      colorValue: 0xFFE2512B,
      isDefault: true,
    ),
    Category(
      id: 'cat-transport',
      name: 'Transporte',
      iconKey: 'bus',
      colorValue: 0xFF3A6EA5,
      isDefault: true,
    ),
    Category(
      id: 'cat-home',
      name: 'Hogar',
      iconKey: 'home',
      colorValue: 0xFF2F6B4F,
      isDefault: true,
    ),
    Category(
      id: 'cat-fun',
      name: 'Ocio',
      iconKey: 'game',
      colorValue: 0xFFE0A526,
      isDefault: true,
    ),
    Category(
      id: 'cat-health',
      name: 'Salud',
      iconKey: 'health',
      colorValue: 0xFFC2416B,
      isDefault: true,
    ),
    Category(
      id: 'cat-study',
      name: 'Educación',
      iconKey: 'study',
      colorValue: 0xFF6B4FA0,
      isDefault: true,
    ),
    Category(
      id: 'cat-other',
      name: 'Otros',
      iconKey: 'tag',
      colorValue: 0xFF8A8173,
      isDefault: true,
    ),
  ];

  static const _merchants = <String, List<String>>{
    'cat-food': [
      'D1',
      'Éxito',
      'Frisby',
      'Panadería La Espiga',
      'Juan Valdez',
      'Crepes & Waffles',
      'Rappi',
    ],
    'cat-transport': ['TransMilenio', 'Uber', 'Terpel', 'DiDi', 'Parqueadero'],
    'cat-home': [
      'Enel',
      'Claro Hogar',
      'Homecenter',
      'Acueducto',
      'Gas Natural',
    ],
    'cat-fun': ['Cine Colombia', 'Spotify', 'Netflix', 'Bar El Mono', 'Steam'],
    'cat-health': ['Farmatodo', 'Cruz Verde', 'Colsanitas', 'Bodytech'],
    'cat-study': [
      'Librería Nacional',
      'Platzi',
      'Fotocopias U',
      'Papelería Panamericana',
    ],
    'cat-other': [
      'Falabella',
      'Mercado Libre',
      'Barbería',
      'Regalo cumpleaños',
    ],
  };

  /// [min, max] en pesos y frecuencia relativa por categoría.
  static const _ranges = <String, (int, int, int)>{
    'cat-food': (6000, 85000, 9),
    'cat-transport': (2950, 38000, 6),
    'cat-home': (45000, 230000, 2),
    'cat-fun': (16900, 95000, 3),
    'cat-health': (9000, 140000, 1),
    'cat-study': (3000, 120000, 2),
    'cat-other': (12000, 180000, 1),
  };

  /// Genera ~6 meses de gastos realistas y deterministas.
  static List<Expense> expenses({DateTime? now}) {
    final today = now ?? DateTime.now();
    final rnd = Random(42);
    final weighted = <String>[
      for (final e in _ranges.entries)
        for (var i = 0; i < e.value.$3; i++) e.key,
    ];
    final list = <Expense>[];
    var id = 0;
    for (var daysAgo = 0; daysAgo < 182; daysAgo++) {
      final day = DateTime(today.year, today.month, today.day - daysAgo);
      final count = rnd.nextInt(10) < 3 ? 0 : 1 + rnd.nextInt(2);
      for (var i = 0; i < count; i++) {
        final cat = weighted[rnd.nextInt(weighted.length)];
        final (min, max, _) = _ranges[cat]!;
        final raw = min + rnd.nextInt(max - min);
        final amount = (raw / 50).round() * 50.0;
        final merchants = _merchants[cat]!;
        list.add(
          Expense(
            id: 'exp-${id++}',
            amount: amount,
            spentAt: day.add(Duration(hours: 8 + rnd.nextInt(13))),
            categoryId: cat,
            merchant: merchants[rnd.nextInt(merchants.length)],
            origin: rnd.nextInt(10) < 3
                ? ExpenseOrigin.ocr
                : ExpenseOrigin.manual,
          ),
        );
      }
    }
    list.sort((a, b) => b.spentAt.compareTo(a.spentAt));
    return list;
  }
}
