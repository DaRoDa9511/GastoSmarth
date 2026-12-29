import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../../features/auth/data/user_profile.dart';
import '../../features/categories/data/category.dart';
import '../../features/expenses/data/expense.dart';

/// Base de datos local SQLite (sqflite) del teléfono.
///
/// Propósito: guardar una **copia offline** de los gastos y categorías del
/// usuario. Al abrir la app sin internet se muestran desde aquí, y sirve
/// para sugerir los comercios frecuentes en el formulario.
///
/// Las columnas son las mismas de las tablas de Supabase (`gs_expenses`,
/// `gs_categories`) más `user_id`, para separar los datos de cada cuenta.
abstract final class LocalDb {
  static const _name = 'gastosmart.db';
  static Future<Database>? _db;

  static Future<Database> get db => _db ??= _open();

  static Future<Database> _open() async {
    // En web, SQLite corre en WebAssembly (web/sqlite3.wasm).
    final factory = kIsWeb ? databaseFactoryFfiWeb : databaseFactory;
    final path = kIsWeb ? _name : '${await getDatabasesPath()}/$_name';
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onUpgrade: (db, from, _) async {
          if (from < 2) await _createProfiles(db);
        },
        onCreate: (db, _) async {
          await _createProfiles(db);
          await db.execute('''
            CREATE TABLE expenses (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              amount REAL NOT NULL,
              spent_at TEXT NOT NULL,
              category_id TEXT,
              merchant TEXT,
              note TEXT,
              receipt_path TEXT,
              origin TEXT NOT NULL DEFAULT 'manual',
              latitude REAL,
              longitude REAL
            )''');
          await db.execute(
            'CREATE INDEX idx_expenses_user ON expenses (user_id, spent_at DESC)',
          );
          await db.execute('''
            CREATE TABLE categories (
              id TEXT PRIMARY KEY,
              user_id TEXT NOT NULL,
              name TEXT NOT NULL,
              icon TEXT,
              color TEXT,
              is_default INTEGER NOT NULL DEFAULT 0
            )''');
        },
      ),
    );
  }

  static Future<void> _createProfiles(Database db) => db.execute('''
    CREATE TABLE profiles (
      id TEXT PRIMARY KEY,
      email TEXT NOT NULL,
      full_name TEXT NOT NULL,
      currency TEXT NOT NULL DEFAULT 'COP',
      language TEXT
    )''');

  // ── Perfil (para abrir la app sin internet) ──

  static Future<UserProfile?> profile(String userId) async {
    final rows = await (await db).query(
      'profiles',
      where: 'id = ?',
      whereArgs: [userId],
    );
    if (rows.isEmpty) return null;
    final r = rows.first;
    return UserProfile(
      id: r['id']! as String,
      email: r['email']! as String,
      fullName: r['full_name']! as String,
      currency: r['currency']! as String,
      language: r['language'] as String?,
    );
  }

  static Future<void> saveProfile(UserProfile p) async {
    await (await db).insert('profiles', {
      'id': p.id,
      'email': p.email,
      'full_name': p.fullName,
      'currency': p.currency,
      'language': p.language,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  // ── Gastos ──

  static Future<List<Expense>> expenses(String userId) async {
    final rows = await (await db).query(
      'expenses',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'spent_at DESC',
    );
    return rows.map(Expense.fromJson).toList();
  }

  /// Reemplaza la copia local con la lista que llegó de la nube.
  static Future<void> replaceExpenses(
    String userId,
    List<Expense> items,
  ) async {
    await (await db).transaction((tx) async {
      await tx.delete('expenses', where: 'user_id = ?', whereArgs: [userId]);
      final batch = tx.batch();
      for (final e in items) {
        batch.insert('expenses', {...e.toJson(), 'user_id': userId});
      }
      await batch.commit(noResult: true);
    });
  }

  static Future<void> saveExpense(String userId, Expense e) async {
    await (await db).insert('expenses', {
      ...e.toJson(),
      'user_id': userId,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  static Future<void> deleteExpense(String id) async {
    await (await db).delete('expenses', where: 'id = ?', whereArgs: [id]);
  }

  /// Comercios donde más compra el usuario (para sugerirlos al registrar).
  static Future<List<String>> frequentMerchants(
    String userId, {
    int limit = 6,
  }) async {
    final rows = await (await db).rawQuery(
      '''
      SELECT merchant, COUNT(*) AS times
      FROM expenses
      WHERE user_id = ? AND merchant IS NOT NULL AND TRIM(merchant) <> ''
      GROUP BY merchant
      ORDER BY times DESC, MAX(spent_at) DESC
      LIMIT ?''',
      [userId, limit],
    );
    return [for (final r in rows) r['merchant']! as String];
  }

  // ── Categorías ──

  static Future<List<Category>> categories(String userId) async {
    final rows = await (await db).query(
      'categories',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'is_default DESC, rowid',
    );
    return [
      for (final r in rows)
        Category.fromJson({...r, 'is_default': r['is_default'] == 1}),
    ];
  }

  static Future<void> replaceCategories(
    String userId,
    List<Category> items,
  ) async {
    await (await db).transaction((tx) async {
      await tx.delete('categories', where: 'user_id = ?', whereArgs: [userId]);
      final batch = tx.batch();
      for (final c in items) {
        batch.insert('categories', {
          ...c.toJson(),
          'user_id': userId,
          'is_default': c.isDefault ? 1 : 0,
        });
      }
      await batch.commit(noResult: true);
    });
  }
}
