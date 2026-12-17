import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

String rupiah(num amount) => NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
).format(amount);

class LedgerOverview extends StatelessWidget {
  const LedgerOverview({
    super.key,
    required this.balance,
    required this.income,
    required this.expense,
    required this.spent,
    required this.budget,
    required this.onBudget,
  });
  final double balance, income, expense, spent, budget;
  final VoidCallback onBudget;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final ratio = budget > 0 ? spent / budget : 0.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: const Color(0xFF193A38),
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo bersih',
                  style: TextStyle(color: Color(0xFFCCDCD8), fontSize: 14),
                ),
                const SizedBox(height: 4),
                Text(
                  rupiah(balance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w700,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFF77908A)),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _Flow(
                        label: 'Pemasukan',
                        value: income,
                        icon: Icons.south_west,
                        color: const Color(0xFFBAE0CC),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _Flow(
                        label: 'Pengeluaran',
                        value: expense,
                        icon: Icons.north_east,
                        color: const Color(0xFFFFCFBC),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Material(
          color: c.surfaceContainerLow,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: onBudget,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.track_changes, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Anggaran ${DateFormat.MMMM('id_ID').format(DateTime.now())}',
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (budget > 0) ...[
                    LinearProgressIndicator(
                      value: ratio.clamp(0.0, 1.0),
                      minHeight: 5,
                      borderRadius: BorderRadius.circular(8),
                      color: spent > budget ? c.error : c.primary,
                      semanticsLabel: 'Pemakaian anggaran bulan ini',
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${rupiah(spent)} dari ${rupiah(budget)} (${(ratio * 100).round()}%)${spent > budget ? ' • Melebihi anggaran ${rupiah(spent - budget)}' : ''}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: c.onSurfaceVariant,
                      ),
                    ),
                  ] else
                    const Text('Atur batas pengeluaran bulanan'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Flow extends StatelessWidget {
  const _Flow({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });
  final String label;
  final double value;
  final IconData icon;
  final Color color;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label, style: TextStyle(color: color, fontSize: 12)),
          ),
        ],
      ),
      const SizedBox(height: 3),
      Text(
        rupiah(value),
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}
