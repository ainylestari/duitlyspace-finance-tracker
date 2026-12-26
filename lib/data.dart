import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

String rp(int v) => 'Rp ${NumberFormat.decimalPattern('id_ID').format(v)}';
DateTime monthStart(DateTime d) => DateTime(d.year, d.month, 1);
DateTime nextMonth(DateTime d) => DateTime(d.year, d.month + 1, 1);
String monthLabel(DateTime d) => DateFormat('MMMM yyyy', 'id_ID').format(d);

class Account {
  final int? id;
  final String name;
  final String type; // cash | ewallet
  final int initial;
  final int balance;
  Account({this.id, required this.name, required this.type, required this.initial, int? balance})
      : balance = balance ?? initial;

  factory Account.fromMap(Map<String, Object?> m) => Account(
        id: m['id'] as int,
        name: m['name'] as String,
        type: m['type'] as String,
        initial: m['initial'] as int,
        balance: m['balance'] as int?,
      );

  String get typeLabel => type == 'cash' ? 'Cash' : 'Dompet Digital';
}

class Category {
  final int id;
  final String name;
  final String type; // income | expense
  final String icon;
  Category({required this.id, required this.name, required this.type, required this.icon});

  factory Category.fromMap(Map<String, Object?> m) => Category(
        id: m['id'] as int,
        name: m['name'] as String,
        type: m['type'] as String,
        icon: m['icon'] as String,
      );
}

class CatTotal {
  final String name;
  final String icon;
  final int total;
  CatTotal(this.name, this.icon, this.total);
}

class Tx {
  final int? id;
  final int accountId;
  final int categoryId;
  final String type; // income | expense
  final int amount;
  final String note;
  final DateTime date;
  final String accountName;
  final String categoryName;
  final String categoryIcon;

  Tx({
    this.id,
    required this.accountId,
    required this.categoryId,
    required this.type,
    required this.amount,
    required this.note,
    required this.date,
    this.accountName = '',
    this.categoryName = '',
    this.categoryIcon = '',
  });

  factory Tx.fromMap(Map<String, Object?> m) => Tx(
        id: m['id'] as int,
        accountId: m['account_id'] as int,
        categoryId: m['category_id'] as int,
        type: m['type'] as String,
        amount: m['amount'] as int,
        note: (m['note'] as String?) ?? '',
        date: DateTime.fromMillisecondsSinceEpoch(m['date'] as int),
        accountName: m['account_name'] as String,
        categoryName: m['category_name'] as String,
        categoryIcon: m['category_icon'] as String,
      );

  Map<String, Object?> toMap() => {
        'account_id': accountId,
        'category_id': categoryId,
        'type': type,
        'amount': amount,
        'note': note,
        'date': date.millisecondsSinceEpoch,
      };
}

class Db {
  static Database? _db;
  static Future<Database> get db async => _db ??= await _open();

  static Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'finance.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (d) => d.execute('PRAGMA foreign_keys = ON'),
      onCreate: (d, v) async {
        await d.execute('CREATE TABLE accounts('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, '
            'type TEXT NOT NULL, initial INTEGER NOT NULL DEFAULT 0)');
        await d.execute('CREATE TABLE categories('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, '
            'type TEXT NOT NULL, icon TEXT NOT NULL)');
        await d.execute('CREATE TABLE transactions('
            'id INTEGER PRIMARY KEY AUTOINCREMENT, '
            'account_id INTEGER NOT NULL REFERENCES accounts(id) ON DELETE CASCADE, '
            'category_id INTEGER NOT NULL REFERENCES categories(id), '
            'type TEXT NOT NULL, amount INTEGER NOT NULL, '
            "note TEXT NOT NULL DEFAULT '', date INTEGER NOT NULL)");
        await d.execute('CREATE INDEX idx_tx_date ON transactions(date)');

        await d.insert('accounts', {'name': 'Dompet Utama', 'type': 'cash', 'initial': 0});
        const expense = [
          ['Makan & Minum', '🍔'], ['Transport', '🚗'], ['Hiburan', '🎮'], ['Belanja', '🛍️'],
          ['Tagihan', '🧾'], ['Kesehatan', '💊'], ['Pendidikan', '📚'], ['Lainnya', '📦'],
        ];
        const income = [
          ['Uang Saku', '🎁'], ['Gaji', '💼'], ['Bonus', '🎉'], ['Lainnya', '💰'],
        ];
        for (final e in expense) {
          await d.insert('categories', {'name': e[0], 'type': 'expense', 'icon': e[1]});
        }
        for (final e in income) {
          await d.insert('categories', {'name': e[0], 'type': 'income', 'icon': e[1]});
        }
      },
    );
  }

  // ---- accounts ----
  static Future<List<Account>> accounts() async {
    final rows = await (await db).rawQuery('''
      SELECT a.id, a.name, a.type, a.initial,
        a.initial + COALESCE(SUM(CASE WHEN t.type='income' THEN t.amount ELSE -t.amount END), 0) AS balance
      FROM accounts a LEFT JOIN transactions t ON t.account_id = a.id
      GROUP BY a.id ORDER BY a.id''');
    return rows.map(Account.fromMap).toList();
  }

  static Future<int> totalAssets() async =>
      (await accounts()).fold<int>(0, (s, a) => s + a.balance);

  static Future<void> insertAccount(Account a) async => (await db)
      .insert('accounts', {'name': a.name, 'type': a.type, 'initial': a.initial});

  static Future<void> updateAccount(Account a) async => (await db).update(
      'accounts', {'name': a.name, 'type': a.type, 'initial': a.initial},
      where: 'id=?', whereArgs: [a.id]);

  static Future<void> deleteAccount(int id) async =>
      (await db).delete('accounts', where: 'id=?', whereArgs: [id]);

  // ---- categories ----
  static Future<List<Category>> categories() async =>
      (await (await db).query('categories', orderBy: 'id')).map(Category.fromMap).toList();

  // ---- transactions ----
  static Future<List<Tx>> txs({DateTime? from, DateTime? to, int? limit}) async {
    final where = <String>[];
    final args = <Object>[];
    if (from != null) {
      where.add('t.date >= ?');
      args.add(from.millisecondsSinceEpoch);
    }
    if (to != null) {
      where.add('t.date < ?');
      args.add(to.millisecondsSinceEpoch);
    }
    final rows = await (await db).rawQuery('''
      SELECT t.*, a.name AS account_name, c.name AS category_name, c.icon AS category_icon
      FROM transactions t
      JOIN accounts a ON a.id = t.account_id
      JOIN categories c ON c.id = t.category_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY t.date DESC, t.id DESC
      ${limit != null ? 'LIMIT $limit' : ''}''', args);
    return rows.map(Tx.fromMap).toList();
  }

  static Future<void> insertTx(Tx t) async => (await db).insert('transactions', t.toMap());

  static Future<void> updateTx(Tx t) async =>
      (await db).update('transactions', t.toMap(), where: 'id=?', whereArgs: [t.id]);

  static Future<void> deleteTx(int id) async =>
      (await db).delete('transactions', where: 'id=?', whereArgs: [id]);

  // ---- aggregates (rentang [from, to)) ----
  static Future<int> sum(String type, DateTime from, DateTime to) async {
    final r = await (await db).rawQuery(
        'SELECT COALESCE(SUM(amount),0) AS s FROM transactions WHERE type=? AND date>=? AND date<?',
        [type, from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]);
    return (r.first['s'] as int?) ?? 0;
  }

  static Future<List<CatTotal>> expenseByCategory(DateTime from, DateTime to) async {
    final r = await (await db).rawQuery('''
      SELECT c.name AS name, c.icon AS icon, SUM(t.amount) AS total
      FROM transactions t JOIN categories c ON c.id = t.category_id
      WHERE t.type='expense' AND t.date>=? AND t.date<?
      GROUP BY c.id ORDER BY total DESC''',
        [from.millisecondsSinceEpoch, to.millisecondsSinceEpoch]);
    return r.map((m) => CatTotal(m['name'] as String, m['icon'] as String, m['total'] as int)).toList();
  }
}
