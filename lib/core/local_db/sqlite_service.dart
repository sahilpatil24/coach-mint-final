import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class SqliteService {
  static Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'coachmint.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Latest snapshot (single row)
    await db.execute('''
      CREATE TABLE snapshot (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        snapshot_date TEXT,
        wallet_balance REAL,
        upcoming_bills_total REAL,
        avg_daily_expense REAL,
        essential_daily_expense REAL,
        safe_to_spend_per_day REAL,
        survival_days REAL,
        resilience_score INTEGER,
        resilience_label TEXT,
        income_trend TEXT,
        risk_flags TEXT,
        balance_curve_14d TEXT,
        synced_at TEXT
      )
    ''');

    // Last 30 days transactions
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        type TEXT,
        amount REAL,
        wallet_balance_after REAL,
        sms_balance REAL,
        category_top TEXT,
        category_sub TEXT,
        merchant TEXT,
        source TEXT,
        transaction_date TEXT,
        synced_at TEXT
      )
    ''');

    // Bills
    await db.execute('''
      CREATE TABLE bills (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        name TEXT,
        amount REAL,
        due_date TEXT,
        is_recurring INTEGER,
        is_paid INTEGER,
        guard_status TEXT,
        synced_at TEXT
      )
    ''');

    // Active goals
    await db.execute('''
      CREATE TABLE goals (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        name TEXT,
        target_amount REAL,
        saved_amount REAL,
        deadline TEXT,
        is_emergency_fund INTEGER,
        status TEXT,
        daily_needed REAL,
        synced_at TEXT
      )
    ''');

    // Unread alerts
    await db.execute('''
      CREATE TABLE alerts (
        id TEXT PRIMARY KEY,
        user_id TEXT,
        alert_type TEXT,
        severity TEXT,
        title TEXT,
        message TEXT,
        is_read INTEGER DEFAULT 0,
        triggered_at TEXT,
        synced_at TEXT
      )
    ''');
  }

  // ── Snapshot ──────────────────────────────────────────────────────────────

  Future<void> upsertSnapshot(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert(
      'snapshot',
      {...data, 'synced_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> getLatestSnapshot() async {
    final db = await database;
    final results = await db.query(
      'snapshot',
      orderBy: 'snapshot_date DESC',
      limit: 1,
    );
    return results.isEmpty ? null : results.first;
  }

  // ── Transactions ──────────────────────────────────────────────────────────

  Future<void> upsertTransaction(Map<String, dynamic> data) async {
    final db = await database;
    await db.insert(
      'transactions',
      {...data, 'synced_at': DateTime.now().toIso8601String()},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getTransactions({int limit = 50}) async {
    final db = await database;
    return db.query(
      'transactions',
      orderBy: 'transaction_date DESC',
      limit: limit,
    );
  }

  // ── Bills ─────────────────────────────────────────────────────────────────

  Future<void> upsertBills(List<Map<String, dynamic>> bills) async {
    final db = await database;
    final batch = db.batch();
    for (final bill in bills) {
      batch.insert(
        'bills',
        {...bill, 'synced_at': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getBills() async {
    final db = await database;
    return db.query('bills', orderBy: 'due_date ASC');
  }

  // ── Goals ─────────────────────────────────────────────────────────────────

  Future<void> upsertGoals(List<Map<String, dynamic>> goals) async {
    final db = await database;
    final batch = db.batch();
    for (final goal in goals) {
      batch.insert(
        'goals',
        {...goal, 'synced_at': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getGoals() async {
    final db = await database;
    return db.query('goals', orderBy: 'is_emergency_fund DESC');
  }

  // ── Alerts ────────────────────────────────────────────────────────────────

  Future<void> upsertAlerts(List<Map<String, dynamic>> alerts) async {
    final db = await database;
    final batch = db.batch();
    for (final alert in alerts) {
      batch.insert(
        'alerts',
        {...alert, 'synced_at': DateTime.now().toIso8601String()},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Map<String, dynamic>>> getAlerts() async {
    final db = await database;
    return db.query('alerts', orderBy: 'triggered_at DESC', limit: 30);
  }

  Future<void> markAlertRead(String alertId) async {
    final db = await database;
    await db.update(
      'alerts',
      {'is_read': 1},
      where: 'id = ?',
      whereArgs: [alertId],
    );
  }

  Future<void> clearAll() async {
    final db = await database;
    await db.delete('snapshot');
    await db.delete('transactions');
    await db.delete('bills');
    await db.delete('goals');
    await db.delete('alerts');
    debugPrint('Local SQLite cache cleared');
  }
}

final sqliteServiceProvider = Provider<SqliteService>((ref) => SqliteService());