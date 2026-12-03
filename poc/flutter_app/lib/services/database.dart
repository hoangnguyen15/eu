import 'package:bank_parser/bank_parser.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Module C (phần lưu trữ): SQLite + chống trùng + tổng hợp.
class TxDatabase {
  TxDatabase._();
  static final TxDatabase instance = TxDatabase._();

  Database? _db;

  Future<Database> get _database async {
    if (_db != null) return _db!;
    final dir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dir, 'bank_tx.db'),
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE transactions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            dedupe_key TEXT UNIQUE,
            bank_name TEXT,
            transaction_type TEXT,
            amount INTEGER,
            balance INTEGER,
            content TEXT,
            transaction_time TEXT,
            source TEXT,
            raw_message TEXT,
            created_at TEXT,
            confidence REAL
          )
        ''');
        await db.execute(
            'CREATE INDEX idx_time ON transactions(transaction_time)');
      },
    );
    return _db!;
  }

  /// Lưu giao dịch. Trả về false nếu trùng (đã tồn tại dedupe_key).
  Future<bool> insert(Transaction t) async {
    final db = await _database;
    final id = await db.insert(
      'transactions',
      {
        'dedupe_key': t.dedupeKey,
        'bank_name': t.bankName,
        'transaction_type': t.direction.code,
        'amount': t.amount,
        'balance': t.balance,
        'content': t.content,
        'transaction_time': t.transactionTime?.toIso8601String(),
        'source': t.source,
        'raw_message': t.rawMessage,
        'created_at': t.createdAt.toIso8601String(),
        'confidence': t.confidence,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
    return id != 0;
  }

  Future<List<Transaction>> query({
    String? bank,
    TxDirection? direction,
    String? search,
  }) async {
    final db = await _database;
    final where = <String>[];
    final args = <Object?>[];
    if (bank != null) {
      where.add('bank_name = ?');
      args.add(bank);
    }
    if (direction != null) {
      where.add('transaction_type = ?');
      args.add(direction.code);
    }
    if (search != null && search.isNotEmpty) {
      where.add('(content LIKE ? OR raw_message LIKE ?)');
      args..add('%$search%')..add('%$search%');
    }
    final rows = await db.query(
      'transactions',
      where: where.isEmpty ? null : where.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'transaction_time DESC, id DESC',
    );
    return rows
        .map((r) => Transaction.fromJson({
              'bank_name': r['bank_name'],
              'transaction_type': r['transaction_type'],
              'amount': r['amount'],
              'balance': r['balance'],
              'content': r['content'],
              'transaction_time': r['transaction_time'],
              'source': r['source'],
              'raw_message': r['raw_message'],
              'created_at': r['created_at'],
              'confidence': r['confidence'],
            }))
        .toList();
  }

  /// Tổng tiền vào/ra trong khoảng [from, to).
  Future<({int inflow, int outflow, int count})> totals(
      DateTime from, DateTime to) async {
    final db = await _database;
    final rows = await db.rawQuery(
      '''
      SELECT transaction_type AS t, COALESCE(SUM(amount),0) AS s, COUNT(*) AS c
      FROM transactions
      WHERE transaction_time >= ? AND transaction_time < ?
      GROUP BY transaction_type
      ''',
      [from.toIso8601String(), to.toIso8601String()],
    );
    var inflow = 0, outflow = 0, count = 0;
    for (final r in rows) {
      final s = (r['s'] as num).toInt();
      count += (r['c'] as num).toInt();
      if (r['t'] == 'IN') inflow = s;
      if (r['t'] == 'OUT') outflow = s;
    }
    return (inflow: inflow, outflow: outflow, count: count);
  }

  Future<int?> latestBalance() async {
    final db = await _database;
    final rows = await db.query('transactions',
        columns: ['balance'],
        where: 'balance IS NOT NULL',
        orderBy: 'transaction_time DESC, id DESC',
        limit: 1);
    return rows.isEmpty ? null : rows.first['balance'] as int?;
  }
}
