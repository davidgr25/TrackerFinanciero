import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import '../models/budget_model.dart';
import '../models/category_model.dart';
import '../models/saving_goal_model.dart';
import '../models/transaction_model.dart';
import 'finance_repository.dart';

class DatabaseHelper implements FinanceRepository {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('finanzas_v2.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final path = kIsWeb ? filePath : join(await getDatabasesPath(), filePath);

    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    }

    return openDatabase(
      path,
      version: 3,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            "ALTER TABLE transactions ADD COLUMN frequency TEXT NOT NULL DEFAULT 'Único / Eventual'",
          );
          await db.execute(
            "ALTER TABLE transactions ADD COLUMN collection_day TEXT NOT NULL DEFAULT ''",
          );
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN auto_register INTEGER NOT NULL DEFAULT 0',
          );
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN is_net_amount INTEGER NOT NULL DEFAULT 1',
          );
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN gross_amount REAL',
          );
        }
        if (oldVersion < 3) {
          await _migrateToV3(db);
        }
      },
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await _createCategoriesTable(db);
    await _seedCategories(db);
    await _createTransactionsTable(db, 'transactions');
    await _createBudgetsTable(db, 'budgets');
    await _createSavingGoalsTable(db);
  }

  Future<void> _migrateToV3(Database db) async {
    await _createCategoriesTable(db);

    final oldTransactions = await db.query(
      'transactions',
      columns: ['category', 'type'],
    );
    for (final transaction in oldTransactions) {
      await db.insert('categories', {
        'name': transaction['category'],
        'type': transaction['type'],
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }

    final oldBudgets = await db.query('budgets', columns: ['category']);
    for (final budget in oldBudgets) {
      await db.insert('categories', {
        'name': budget['category'],
        'type': TransactionType.gasto.name,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await _seedCategories(db);

    await _createTransactionsTable(db, 'transactions_v3');
    await db.execute('''
      INSERT INTO transactions_v3 (
        id, title, amount, type, category_id, payment_method, date,
        is_recurring, note, frequency, collection_day, auto_register,
        is_net_amount, gross_amount
      )
      SELECT
        t.id, t.title, t.amount, t.type, c.id, t.payment_method, t.date,
        t.is_recurring, t.note, t.frequency, t.collection_day, t.auto_register,
        t.is_net_amount, t.gross_amount
      FROM transactions t
      JOIN categories c ON c.name = t.category AND c.type = t.type
    ''');
    await db.execute('DROP TABLE transactions');
    await db.execute('ALTER TABLE transactions_v3 RENAME TO transactions');

    await _createBudgetsTable(db, 'budgets_v3');
    await db.execute('''
      INSERT INTO budgets_v3 (id, category_id, category_type, period, limit_amount)
      SELECT b.id, c.id, 'gasto', strftime('%Y-%m', 'now', 'localtime'), b.limit_amount
      FROM budgets b
      JOIN categories c ON c.name = b.category AND c.type = 'gasto'
    ''');
    await db.execute('DROP TABLE budgets');
    await db.execute('ALTER TABLE budgets_v3 RENAME TO budgets');

    await db.execute('''
      ALTER TABLE saving_goals
      ADD COLUMN goal_type TEXT NOT NULL DEFAULT 'ahorro'
      CHECK (goal_type IN ('ahorro', 'deuda'))
    ''');
    await db.execute(
      'ALTER TABLE saving_goals ADD COLUMN monthly_amount REAL NOT NULL DEFAULT 0',
    );
    await db.execute(
      'ALTER TABLE saving_goals ADD COLUMN annual_interest_rate REAL NOT NULL DEFAULT 0',
    );
  }

  Future<void> _createCategoriesTable(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('gasto', 'ingreso')),
        UNIQUE (name, type),
        UNIQUE (id, type)
      )
    ''');
  }

  Future<void> _createTransactionsTable(Database db, String tableName) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        amount REAL NOT NULL,
        type TEXT NOT NULL CHECK (type IN ('gasto', 'ingreso')),
        category_id INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        date TEXT NOT NULL,
        is_recurring INTEGER NOT NULL,
        note TEXT,
        frequency TEXT NOT NULL DEFAULT 'Único / Eventual',
        collection_day TEXT NOT NULL DEFAULT '',
        auto_register INTEGER NOT NULL DEFAULT 0,
        is_net_amount INTEGER NOT NULL DEFAULT 1,
        gross_amount REAL,
        FOREIGN KEY (category_id, type)
          REFERENCES categories (id, type)
          ON UPDATE CASCADE ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> _createBudgetsTable(Database db, String tableName) async {
    await db.execute('''
      CREATE TABLE $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER NOT NULL,
        category_type TEXT NOT NULL DEFAULT 'gasto'
          CHECK (category_type = 'gasto'),
        period TEXT NOT NULL
          CHECK (
            length(period) = 7 AND
            substr(period, 5, 1) = '-' AND
            substr(period, 1, 4) GLOB '[0-9][0-9][0-9][0-9]' AND
            substr(period, 6, 2) BETWEEN '01' AND '12'
          ),
        limit_amount REAL NOT NULL,
        UNIQUE (category_id, period),
        FOREIGN KEY (category_id, category_type)
          REFERENCES categories (id, type)
          ON UPDATE CASCADE ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> _createSavingGoalsTable(Database db) async {
    await db.execute('''
      CREATE TABLE saving_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        current_amount REAL NOT NULL,
        target_amount REAL NOT NULL,
        target_date TEXT NOT NULL,
        goal_type TEXT NOT NULL DEFAULT 'ahorro'
          CHECK (goal_type IN ('ahorro', 'deuda')),
        monthly_amount REAL NOT NULL DEFAULT 0,
        annual_interest_rate REAL NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _seedCategories(Database db) async {
    const expenses = [
      'Alimentación',
      'Transporte',
      'Servicios',
      'Ocio',
      'Salud',
      'Educación',
      'Compras',
      'Otros',
    ];
    const incomes = [
      'Nómina / Sueldo',
      'Freelance / Honorarios',
      'Horas extras / Bonos',
      'Rentas / Alquileres',
      'Inversiones / Rendimientos',
      'Ventas',
      'Préstamos / Devoluciones',
      'Otros ingresos',
    ];

    for (final name in expenses) {
      await db.insert('categories', {
        'name': name,
        'type': TransactionType.gasto.name,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final name in incomes) {
      await db.insert('categories', {
        'name': name,
        'type': TransactionType.ingreso.name,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  @override
  Future<int> insertTransaction(TransactionModel item) async {
    final db = await instance.database;
    final categoryId = await _categoryId(db, item.category, item.type.name);
    final values = item.toMap()
      ..remove('category')
      ..['category_id'] = categoryId;
    return db.insert('transactions', values);
  }

  @override
  Future<int> updateTransaction(TransactionModel item) async {
    if (item.id == null) {
      throw ArgumentError.value(item.id, 'item.id', 'An ID is required');
    }
    final db = await instance.database;
    final categoryId = await _categoryId(db, item.category, item.type.name);
    final values = item.toMap()
      ..remove('id')
      ..remove('category')
      ..['category_id'] = categoryId;
    return db.update(
      'transactions',
      values,
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  @override
  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT t.*, c.name AS category
      FROM transactions t
      JOIN categories c ON c.id = t.category_id
      ORDER BY t.date DESC
    ''');
    return result.map(TransactionModel.fromMap).toList();
  }

  @override
  Future<int> deleteTransaction(int id) async {
    final db = await instance.database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> insertOrUpdateBudget(BudgetModel budget) async {
    final db = await instance.database;
    final categoryId = await _categoryId(
      db,
      budget.category,
      TransactionType.gasto.name,
    );
    return db.insert('budgets', {
      'id': budget.id,
      'category_id': categoryId,
      'category_type': TransactionType.gasto.name,
      'period': budget.period,
      'limit_amount': budget.limitAmount,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<List<BudgetModel>> getAllBudgets({String? period}) async {
    final db = await instance.database;
    final result = await db.rawQuery('''
      SELECT b.id, c.name AS category, b.period, b.limit_amount
      FROM budgets b
      JOIN categories c ON c.id = b.category_id
      ${period == null ? '' : 'WHERE b.period = ?'}
      ORDER BY b.period DESC, c.name
      ''', period == null ? null : [period]);
    return result.map(BudgetModel.fromMap).toList();
  }

  @override
  Future<int> deleteBudget(int id) async {
    final db = await instance.database;
    return db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  @override
  Future<int> insertSavingGoal(SavingGoalModel goal) async {
    final db = await instance.database;
    return db.insert('saving_goals', goal.toMap()..remove('id'));
  }

  @override
  Future<int> updateSavingGoal(SavingGoalModel goal) async {
    if (goal.id == null) {
      throw ArgumentError.value(goal.id, 'goal.id', 'An ID is required');
    }
    final db = await instance.database;
    return db.update(
      'saving_goals',
      goal.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [goal.id],
    );
  }

  @override
  Future<List<SavingGoalModel>> getAllGoals() async {
    final db = await instance.database;
    final result = await db.query('saving_goals');
    return result.map(SavingGoalModel.fromMap).toList();
  }

  @override
  Future<int> deleteSavingGoal(int id) async {
    final db = await instance.database;
    return db.delete('saving_goals', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<CategoryModel>> getAllCategories({TransactionType? type}) async {
    final db = await instance.database;
    final result = await db.query(
      'categories',
      where: type == null ? null : 'type = ?',
      whereArgs: type == null ? null : [type.name],
      orderBy: 'name',
    );
    return result.map(CategoryModel.fromMap).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await instance.database;
    return db.insert('categories', category.toMap()..remove('id'));
  }

  Future<int> deleteCategory(int id) async {
    final db = await instance.database;
    return db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> _categoryId(Database db, String name, String type) async {
    final result = await db.query(
      'categories',
      columns: ['id'],
      where: 'name = ? AND type = ?',
      whereArgs: [name, type],
      limit: 1,
    );
    if (result.isEmpty) {
      throw StateError('La categoría "$name" ($type) no está registrada.');
    }
    return result.single['id'] as int;
  }

  Future<void> clearAllData() async {
    final db = await instance.database;
    await db.delete('transactions');
    await db.delete('budgets');
    await db.delete('saving_goals');
  }
}
