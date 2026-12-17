// File: lib/services/database_helper.dart
// Pengelolaan Basis Data Lokal Menggunakan SQLite (Teknik Data Persistence 1)
// Menerapkan konsep Asynchronous Programming (Future, async, await) untuk semua operasi I/O database.

import 'package:sqflite/sqflite.dart';

import 'receipt_store.dart';

import 'package:path/path.dart'; // Utilitas manipulasi path direktori berkas

import '../models/transaction_model.dart'; // Model data transaksi keuangan

class DatabaseHelper {
  // Singleton pattern: memastikan hanya ada satu instance DatabaseHelper yang aktif
  static final DatabaseHelper instance = DatabaseHelper();
  final String? pathOverride;
  final DatabaseFactory? factoryOverride;
  final ReceiptStore? receipts;
  Future<Database>? _opening;

  DatabaseHelper({this.pathOverride, this.factoryOverride, this.receipts});

  ReceiptStore get _receipts => receipts ?? ReceiptStore.instance;

  // Getter asinkron untuk mengambil instance database SQLite
  // Mengembalikan objek Database di dalam Future untuk mencegah UI thread terblokir
  Future<Database> get database async {
    // Semua pemanggil awal berbagi operasi buka yang sama.
    try {
      return await (_opening ??= _initDB());
    } catch (_) {
      _opening = null;
      rethrow;
    }
  }

  // Fungsi inisialisasi basis data secara asinkron
  Future<Database> _initDB() async {
    final factory = factoryOverride ?? databaseFactory;
    final path =
        pathOverride ?? join(await factory.getDatabasesPath(), 'fintrack.db');
    return factory.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 2,
        onCreate: _createDB,
        onUpgrade: (db, oldVersion, newVersion) async {
          // Kolom opsional: baris versi UTS tetap utuh dan bernilai null.
          if (oldVersion < 2) {
            await db.execute(
              'ALTER TABLE transactions ADD COLUMN receipt_name TEXT',
            );
          }
        },
      ),
    );
  }

  // Fungsi pembuatan tabel transaksi saat basis data pertama kali dibuat
  Future<void> _createDB(Database db, int version) async {
    // Definisi tipe data SQL: INTEGER, TEXT, REAL
    const idType = 'INTEGER PRIMARY KEY AUTOINCREMENT';
    const textType = 'TEXT NOT NULL';
    const realType = 'REAL NOT NULL';
    const textNullable = 'TEXT';

    // Eksekusi DDL query SQL untuk membuat tabel 'transactions'
    await db.execute('''
      CREATE TABLE transactions (
        id $idType,
        title $textType,
        amount $realType,
        type $textType,
        category $textType,
        date $textType,
        note $textNullable,
        receipt_name $textNullable
      )
    ''');
  }

  // CREATE: Menyimpan transaksi baru ke basis data SQLite
  // Mengembalikan ID transaksi yang baru di-generate
  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await database; // Tunggu koneksi database terbuka (asinkron)
    final id = await db.insert(
      'transactions', // Nama tabel target
      transaction.toMap(), // Data dalam format Map
      conflictAlgorithm:
          ConflictAlgorithm.replace, // Ganti jika terjadi konflik kunci
    );
    return id; // Kembalikan primary key baru
  }

  // READ: Mengambil seluruh data transaksi dengan fleksibilitas filter dan pencarian
  Future<List<TransactionModel>> getAllTransactions({
    String? filterType, // Filter 'income', 'expense', atau null untuk semua
    String? searchKeyword, // Kata kunci pencarian judul atau kategori
  }) async {
    final db = await database; // Tunggu akses database selesai
    String? whereClause; // Klausul WHERE SQL
    List<dynamic> whereArgs = []; // Parameter proteksi dari SQL Injection

    List<String> conditions = [];

    // Filter berdasarkan tipe transaksi jika ditentukan
    if (filterType != null && filterType != 'all') {
      conditions.add('type = ?');
      whereArgs.add(filterType);
    }

    // Filter berdasarkan kata kunci pencarian jika pengguna mengetik di search bar
    if (searchKeyword != null && searchKeyword.trim().isNotEmpty) {
      conditions.add('(title LIKE ? OR category LIKE ? OR note LIKE ?)');
      final term = '%${searchKeyword.trim()}%';
      whereArgs.addAll([term, term, term]);
    }

    if (conditions.isNotEmpty) {
      whereClause = conditions.join(' AND ');
    }

    // Eksekusi query SELECT dengan pengurutan tanggal terbaru di urutan teratas
    final result = await db.query(
      'transactions',
      where: whereClause,
      whereArgs: whereArgs.isNotEmpty ? whereArgs : null,
      orderBy: 'date DESC, id DESC', // Urutkan dari data paling baru
    );

    // Konversi hasil List<Map> menjadi List<TransactionModel>
    return result.map((json) => TransactionModel.fromMap(json)).toList();
  }

  // READ: Menghitung total saldo, total pemasukan, dan total pengeluaran secara agregat SQL
  Future<Map<String, double>> getSummaryTotals() async {
    final db = await database;

    // Hitung total pemasukan menggunakan fungsi agregat SUM()
    final incomeResult = await db.rawQuery(
      "SELECT SUM(amount) as total FROM transactions WHERE type = 'income'",
    );
    // Hitung total pengeluaran menggunakan fungsi agregat SUM()
    final expenseResult = await db.rawQuery(
      "SELECT SUM(amount) as total FROM transactions WHERE type = 'expense'",
    );

    final double totalIncome =
        (incomeResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final double totalExpense =
        (expenseResult.first['total'] as num?)?.toDouble() ?? 0.0;
    final double netBalance =
        totalIncome - totalExpense; // Saldo bersih = pemasukan - pengeluaran

    return {
      'income': totalIncome,
      'expense': totalExpense,
      'balance': netBalance,
    };
  }

  // Batas akhir eksklusif: transaksi tepat di awal bulan berikutnya tidak ikut.
  Future<double> getMonthlyExpense(DateTime month) async {
    final db = await database;
    final start = DateTime(month.year, month.month).toIso8601String();
    final end = DateTime(month.year, month.month + 1).toIso8601String();
    final result = await db.rawQuery(
      "SELECT SUM(amount) AS total FROM transactions WHERE type = 'expense' AND date >= ? AND date < ?",
      [start, end],
    );
    return (result.single['total'] as num?)?.toDouble() ?? 0.0;
  }

  // READ: Menghitung pengeluaran per kategori untuk visualisasi statistik
  Future<Map<String, double>> getCategoryBreakdown({
    String type = 'expense',
  }) async {
    final db = await database;
    final result = await db.rawQuery(
      '''
      SELECT category, SUM(amount) as total 
      FROM transactions 
      WHERE type = ? 
      GROUP BY category 
      ORDER BY total DESC
    ''',
      [type],
    );

    Map<String, double> breakdown = {};
    for (var row in result) {
      final category = row['category'] as String;
      final total = (row['total'] as num).toDouble();
      breakdown[category] = total;
    }
    return breakdown;
  }

  // UPDATE: Memperbarui data transaksi yang sudah tersimpan
  Future<int> updateTransaction(TransactionModel transaction) async {
    final db = await database;
    final id = transaction.id;
    if (id == null) return 0;
    String? oldReceipt;
    final count = await db.transaction((txn) async {
      oldReceipt = await _receiptFor(txn, id);
      return txn.update(
        'transactions',
        transaction.toMap(),
        where: 'id = ?',
        whereArgs: [id],
      );
    });
    // Jangan buang foto lama sebelum perubahan DB berhasil.
    if (count > 0 && oldReceipt != transaction.receiptName) {
      await _receipts.remove(oldReceipt);
    }
    return count;
  }

  // DELETE: Menghapus satu transaksi dari database berdasarkan primary key ID
  Future<int> deleteTransaction(int id) async {
    final db = await database;
    String? oldReceipt;
    final count = await db.transaction((txn) async {
      oldReceipt = await _receiptFor(txn, id);
      return txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
    if (count > 0) await _receipts.remove(oldReceipt);
    return count;
  }

  // DELETE: Menghapus seluruh data transaksi (Fitur Reset Database)
  Future<int> clearAllTransactions() async {
    final db = await database;
    List<Map<String, Object?>> rows = [];
    final count = await db.transaction((txn) async {
      rows = await txn.query(
        'transactions',
        columns: ['receipt_name'],
        where: 'receipt_name IS NOT NULL',
      );
      return txn.delete('transactions');
    });
    for (final row in rows) {
      await _receipts.remove(row['receipt_name'] as String?);
    }
    return count;
  }

  Future<String?> _receiptFor(DatabaseExecutor db, int id) async {
    final rows = await db.query(
      'transactions',
      columns: ['receipt_name'],
      where: 'id = ?',
      whereArgs: [id],
    );
    return rows.isEmpty ? null : rows.first['receipt_name'] as String?;
  }

  Future<void> close() async {
    final db = await _opening;
    _opening = null;
    await db?.close();
  }
}
