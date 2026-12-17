import 'package:fintrack_app/models/transaction_model.dart';
import 'package:fintrack_app/screens/ledger_screen.dart';
import 'package:fintrack_app/services/database_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _LedgerFixture extends Fake implements DatabaseHelper {
  @override
  Future<List<TransactionModel>> getAllTransactions({
    String? filterType,
    String? searchKeyword,
  }) async => [
    TransactionModel(
      title: 'Makan uji',
      type: 'expense',
      amount: 15000,
      date: DateTime(2026, 12, 2),
      category: 'Makanan',
    ),
    TransactionModel(
      title: 'Gaji uji',
      type: 'income',
      amount: 300000,
      date: DateTime(2026, 12, 1),
      category: 'Gaji',
    ),
  ];
  @override
  Future<Map<String, double>> getSummaryTotals() async => {
    'balance': 285000,
    'income': 300000,
    'expense': 15000,
  };
  @override
  Future<double> getMonthlyExpense(DateTime month) async => 15000;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late DatabaseHelper db;
  setUpAll(() async {
    sqfliteFfiInit();
    await initializeDateFormatting('id_ID');
  });
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    db = DatabaseHelper(
      pathOverride: inMemoryDatabasePath,
      factoryOverride: databaseFactoryFfi,
    );
  });
  tearDown(() => db.close());

  Future<void> insert(
    String title,
    String type,
    double amount,
    DateTime date,
  ) async {
    await db.insertTransaction(
      TransactionModel(
        title: title,
        type: type,
        amount: amount,
        date: date,
        category: type == 'income' ? 'Gaji' : 'Makanan',
      ),
    );
  }

  test(
    'anggaran hanya mencakup bulan pilihan dan transaksi pengeluaran',
    () async {
      await insert('Lama', 'expense', 100, DateTime(2025, 11, 30, 23, 59));
      await insert('Bulan ini', 'expense', 25, DateTime(2025, 12));
      await insert('Pemasukan', 'income', 90, DateTime(2025, 12));
      await insert('Berikutnya', 'expense', 400, DateTime(2026));
      expect(await db.getMonthlyExpense(DateTime(2025, 12, 24)), 25);
      expect((await db.getSummaryTotals())['expense'], 525);
      expect(await db.getMonthlyExpense(DateTime(2026, 2)), 0);
    },
  );

  testWidgets(
    'riwayat bisa difilter, dicari, dan dikembalikan pada layar sempit',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: LedgerScreen(
            database: _LedgerFixture(),
            onThemeChanged: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle(
        const Duration(milliseconds: 100),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 5),
      );
      final ledger = find
          .descendant(
            of: find.byType(CustomScrollView),
            matching: find.byType(Scrollable),
          )
          .first;
      expect(find.text('Riwayat transaksi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Gaji uji'),
        100,
        scrollable: ledger,
      );
      expect(find.text('Gaji uji'), findsOneWidget);
      final expenseFilter = find.widgetWithText(ChoiceChip, 'Pengeluaran');
      await tester.ensureVisible(expenseFilter);
      await tester.tap(expenseFilter);
      await tester.pumpAndSettle();
      expect(find.text('Makan uji'), findsOneWidget);
      expect(find.text('Gaji uji'), findsNothing);
      await tester.enterText(find.byType(TextField), 'tak ditemukan');
      await tester.pumpAndSettle();
      expect(find.text('Tidak ada transaksi yang cocok.'), findsOneWidget);
      await tester.ensureVisible(find.text('Reset filter'));
      await tester.tap(find.text('Reset filter'));
      await tester.pumpAndSettle();
      expect(find.text('Gaji uji'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
