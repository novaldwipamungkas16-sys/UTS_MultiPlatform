import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fintrack_app/models/transaction_model.dart';
import 'package:fintrack_app/services/database_helper.dart';
import 'package:fintrack_app/services/receipt_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(sqfliteFfiInit);
  late Directory sandbox;
  late DatabaseHelper helper;
  late ReceiptStore store;
  late String dbPath;
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+a/r8AAAAASUVORK5CYII=',
  );

  setUp(() async {
    sandbox = await Directory.systemTemp.createTemp('fintrack_receipt_');
    dbPath = p.join(sandbox.path, 'fintrack.db');
    store = ReceiptStore(documents: () async => sandbox);
    helper = DatabaseHelper(
      pathOverride: dbPath,
      factoryOverride: databaseFactoryFfi,
      receipts: store,
    );
  });
  tearDown(() async {
    await helper.close();
    await sandbox.delete(recursive: true);
  });

  TransactionModel sample(String? receipt) => TransactionModel(
    title: 'Struk makan',
    amount: 25000,
    type: 'expense',
    category: 'Makanan',
    date: DateTime(2026, 12, 14),
    receiptName: receipt,
  );

  test('migrasi DB versi 1 mempertahankan transaksi lama', () async {
    final old = await databaseFactoryFfi.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) => db.execute(
          '''CREATE TABLE transactions (
        id INTEGER PRIMARY KEY, title TEXT NOT NULL, amount REAL NOT NULL,
        type TEXT NOT NULL, category TEXT NOT NULL, date TEXT NOT NULL, note TEXT)''',
        ),
      ),
    );
    await old.insert(
      'transactions',
      sample(null).toMap()..remove('receipt_name'),
    );
    await old.close();
    final result = (await helper.getAllTransactions()).single;
    expect(result.title, 'Struk makan');
    expect(result.amount, 25000);
    expect(result.receiptName, isNull);
    expect(await (await helper.database).getVersion(), 2);
  });

  test(
    'foto dan transaksi bertahan setelah sumber dihapus dan DB dibuka ulang',
    () async {
      final source = await File(p.join(sandbox.path, 'gallery.png'))
          .writeAsBytes(png);
      final name = await store.persist(XFile(source.path));
      final id = await helper.insertTransaction(sample(name));
      await source.delete();
      await helper.close();
      final row = (await helper.getAllTransactions()).single;
      expect(row.id, id);
      expect(row.receiptName, name);
      expect(await (await store.resolve(name)).readAsBytes(), png);
      expect(row.copyWith(title: 'Judul baru').receiptName, name);
      expect(await helper.deleteTransaction(id), 1);
      expect(await (await store.resolve(name)).exists(), isFalse);
    },
  );

  test('mengganti dan melepas foto membersihkan salinan lama; reset membersihkan lampiran', () async {
    final source = XFile.fromData(png);
    final original = await store.persist(source);
    final id = await helper.insertTransaction(sample(original));
    final replacement = await store.persist(source);
    expect(
      await helper.updateTransaction(sample(replacement).copyWith(id: id)),
      1,
    );
    expect(await (await store.resolve(original)).exists(), isFalse);
    expect(await (await store.resolve(replacement)).exists(), isTrue);
    expect(await helper.updateTransaction(sample(null).copyWith(id: id)), 1);
    expect(await (await store.resolve(replacement)).exists(), isFalse);
    expect((await helper.getAllTransactions()).single.receiptName, isNull);
    final forReset = await store.persist(source);
    await helper.insertTransaction(sample(forReset));
    expect(await helper.clearAllTransactions(), 2);
    expect(await (await store.resolve(forReset)).exists(), isFalse);
  });

  test('menolak path di luar penyimpanan dan foto kosong atau rusak', () async {
    await expectLater(store.resolve('../other'), throwsFormatException);
    await expectLater(
      store.validate(XFile.fromData(Uint8List(0))),
      throwsFormatException,
    );
    await expectLater(
      store.validate(XFile.fromData(Uint8List.fromList([1, 2, 3]))),
      throwsFormatException,
    );
  });
}
