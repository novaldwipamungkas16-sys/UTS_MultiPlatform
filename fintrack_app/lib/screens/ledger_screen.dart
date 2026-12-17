import 'package:flutter/material.dart';

import '../models/transaction_model.dart';
import '../services/database_helper.dart';
import '../services/preference_service.dart';
import '../services/quote_service.dart';
import '../widgets/ledger_overview.dart';
import 'add_edit_transaction_screen.dart';
import 'settings_screen.dart';
import 'statistics_screen.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.onThemeChanged,
    this.database,
    this.brand,
  });
  final ValueChanged<bool> onThemeChanged;
  final DatabaseHelper? database;
  final Widget? brand;
  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  final _search = TextEditingController();
  List<TransactionModel> _all = [];
  String _filter = 'all', _name = '', _tip = '';
  double _budget = 0, _monthly = 0;
  Map<String, double> _totals = {};
  bool _loading = true, _failed = false, _tipLoading = false;
  int _revision = 0;
  DatabaseHelper get _db => widget.database ?? DatabaseHelper.instance;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final revision = ++_revision;
    try {
      final (all, totals, monthly, name, budget) = await (
        _db.getAllTransactions(),
        _db.getSummaryTotals(),
        _db.getMonthlyExpense(DateTime.now()),
        PreferenceService.getUserName(),
        PreferenceService.getMonthlyBudget(),
      ).wait;
      if (!mounted || revision != _revision) return;
      setState(() {
        _all = all;
        _totals = totals;
        _monthly = monthly;
        _name = name;
        _budget = budget;
        _loading = false;
        _failed = false;
      });
    } catch (_) {
      if (mounted && revision == _revision) {
        setState(() {
          _loading = false;
          _failed = true;
        });
      }
    }
  }

  // Pencarian memakai hasil baca terakhir, tanpa kueri baru untuk tiap ketikan.
  List<TransactionModel> get _visible {
    final q = _search.text.trim().toLowerCase();
    return _all
        .where(
          (tx) =>
              (_filter == 'all' || tx.type == _filter) &&
              (tx.title.toLowerCase().contains(q) ||
                  tx.category.toLowerCase().contains(q)),
        )
        .toList();
  }

  Future<void> _loadTip() async {
    if (_tipLoading) return;
    setState(() => _tipLoading = true);
    try {
      final tip = await QuoteService.fetchDailyFinancialTip();
      if (mounted) setState(() => _tip = tip);
    } catch (_) {
      if (mounted) setState(() => _tip = 'Tips gagal dimuat. Coba lagi.');
    } finally {
      if (mounted) setState(() => _tipLoading = false);
    }
  }

  Future<void> _delete(TransactionModel tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Hapus transaksi?'),
        content: Text('Catatan “${tx.title}” dan lampirannya akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await _db.deleteTransaction(tx.id!);
      if (!mounted) return;
      await _load();
      if (mounted) _notify('Transaksi dihapus');
    } catch (_) {
      if (mounted) _notify('Transaksi gagal dihapus. Coba lagi.');
    }
  }

  void _notify(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  Future<void> _edit([TransactionModel? tx]) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AddEditTransactionScreen(transaction: tx),
      ),
    );
    if (saved == true && mounted) await _load();
  }

  Future<void> _settings() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          onThemeChanged: widget.onThemeChanged,
          onDataReset: _load,
        ),
      ),
    );
    if (mounted) await _load();
  }

  void _stats() => Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => const StatisticsScreen()));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final visible = _visible;
    final filtering = _search.text.trim().isNotEmpty || _filter != 'all';
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            if (widget.brand case final brand?) ...[
              brand,
              const SizedBox(width: 9),
            ],
            const Text('FinTrack'),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Statistik kategori',
            onPressed: _stats,
            icon: const Icon(Icons.bar_chart_rounded),
          ),
          IconButton(
            tooltip: 'Pengaturan',
            onPressed: _settings,
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Memuat transaksi',
              ),
            )
          : _failed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Data keuangan gagal dimuat.'),
                  FilledButton(
                    onPressed: _load,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 660),
                child: RefreshIndicator(
                  onRefresh: _load,
                  child: CustomScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                        sliver: SliverList.list(
                          children: [
                            if (_name.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Text(
                                  'Ringkasan $_name',
                                  style: theme.textTheme.titleMedium,
                                ),
                              ),
                            LedgerOverview(
                              balance: _totals['balance'] ?? 0,
                              income: _totals['income'] ?? 0,
                              expense: _totals['expense'] ?? 0,
                              spent: _monthly,
                              budget: _budget,
                              onBudget: _settings,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Riwayat transaksi',
                              style: theme.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            TextField(
                              controller: _search,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                hintText: 'Cari judul atau kategori',
                                prefixIcon: const Icon(Icons.search),
                                suffixIcon: _search.text.isEmpty
                                    ? null
                                    : IconButton(
                                        tooltip: 'Hapus pencarian',
                                        icon: const Icon(Icons.close),
                                        onPressed: () =>
                                            setState(_search.clear),
                                      ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 7,
                              children: [
                                for (final (key, label) in [
                                  ('all', 'Semua'),
                                  ('income', 'Pemasukan'),
                                  ('expense', 'Pengeluaran'),
                                ])
                                  ChoiceChip(
                                    label: Text(label),
                                    selected: _filter == key,
                                    onSelected: (_) =>
                                        setState(() => _filter = key),
                                  ),
                              ],
                            ),
                            if (filtering)
                              Text(
                                '${visible.length} hasil',
                                style: theme.textTheme.labelMedium,
                              ),
                            if (visible.isEmpty)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      filtering
                                          ? 'Tidak ada transaksi yang cocok.'
                                          : 'Belum ada transaksi.',
                                      style: theme.textTheme.titleSmall,
                                    ),
                                    if (filtering)
                                      TextButton(
                                        onPressed: () => setState(() {
                                          _search.clear();
                                          _filter = 'all';
                                        }),
                                        child: const Text('Reset filter'),
                                      )
                                    else
                                      const Text(
                                        'Ketuk Catat transaksi untuk mulai.',
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        sliver: SliverList.builder(
                          itemCount: visible.length,
                          itemBuilder: (context, i) {
                            final tx = visible[i];
                            final income = tx.type == 'income';
                            return Column(
                              key: ValueKey(tx.id),
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  leading: CircleAvatar(
                                    child: Icon(
                                      income
                                          ? Icons.south_west
                                          : Icons.north_east,
                                    ),
                                  ),
                                  title: Text(tx.title),
                                  subtitle: Text(
                                    '${tx.category}${tx.receiptName == null ? '' : '\nAda bukti transaksi'}',
                                  ),
                                  onTap: () => _edit(tx),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '${income ? '+' : '−'}${rupiah(tx.amount)}',
                                      ),
                                      PopupMenuButton<String>(
                                        tooltip: 'Opsi ${tx.title}',
                                        onSelected: (_) => _delete(tx),
                                        itemBuilder: (_) => [
                                          const PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Hapus transaksi'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                            );
                          },
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                          child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            leading: const Icon(Icons.lightbulb_outline),
                            title: const Text('Tips keuangan'),
                            onExpansionChanged: (open) {
                              if (open && _tip.isEmpty) _loadTip();
                            },
                            children: [
                              if (_tipLoading)
                                const LinearProgressIndicator(
                                  semanticsLabel: 'Memuat tips',
                                )
                              else
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(_tip),
                                  trailing: IconButton(
                                    tooltip: 'Muat tips lagi',
                                    onPressed: _loadTip,
                                    icon: const Icon(Icons.refresh),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _edit,
        icon: const Icon(Icons.add),
        label: const Text('Catat transaksi'),
      ),
    );
  }
}
