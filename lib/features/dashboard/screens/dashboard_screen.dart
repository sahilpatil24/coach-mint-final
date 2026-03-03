import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../app/theme.dart';
import '../../../core/supabase/realtime_service.dart';
import '../../../core/supabase/supabase_client.dart';
import '../../../core/sms/sms_listener.dart';
import '../../../shared/models.dart';
import '../../../shared/repositories.dart';
import '../../../shared/widgets.dart';

// ── Providers ─────────────────────────────────────────────────────────────

final latestSnapshotProvider = FutureProvider.autoDispose<FinancialSnapshot?>((ref) async {
  final repo = ref.watch(snapshotRepoProvider);
  return repo.getLatest();
});

final weeklyBreakdownProvider = FutureProvider.autoDispose<Map<String, double>>((ref) async {
  final repo = ref.watch(transactionRepoProvider);
  return repo.getWeeklyBreakdown();
});

final recentTransactionsProvider = FutureProvider.autoDispose<List<TransactionModel>>((ref) async {
  final repo = ref.watch(transactionRepoProvider);
  return repo.getRecent(limit: 5);
});

// ── Screen ────────────────────────────────────────────────────────────────

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _startSmsListener();
  }

  Future<void> _startSmsListener() async {
    final sms = ref.read(smsListenerProvider);
    await sms.startListening();
  }

  @override
  Widget build(BuildContext context) {
    final snapshotAsync = ref.watch(latestSnapshotProvider);
    final breakdownAsync = ref.watch(weeklyBreakdownProvider);
    final txAsync = ref.watch(recentTransactionsProvider);

    return Scaffold(
      backgroundColor: AppTheme.surface,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppTheme.brand,
          backgroundColor: AppTheme.surfaceCard,
          onRefresh: () async {
            ref.invalidate(latestSnapshotProvider);
            ref.invalidate(weeklyBreakdownProvider);
            ref.invalidate(recentTransactionsProvider);
          },
          child: CustomScrollView(
            slivers: [
              // ── App bar ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                  child: Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('CoachMint',
                              style: TextStyle(
                                  fontFamily: 'Syne',
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  color: AppTheme.brand)),
                          Text('Your financial coach',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: AppTheme.textMuted)),
                        ],
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => context.push('/summary'),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.surfaceCard,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppTheme.border),
                          ),
                          child: const Icon(Icons.calendar_view_week_rounded,
                              color: AppTheme.textSecondary, size: 20),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 20)),

              // ── Hero card: SPD + Resilience ──
              SliverToBoxAdapter(
                child: snapshotAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LoadingShimmer(height: 180),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (snapshot) {
                    if (snapshot == null) {
                      return _NoDataCard(
                        onImport: () async {
                          final sms = ref.read(smsListenerProvider);
                          await sms.importExistingSms();
                          ref.invalidate(latestSnapshotProvider);
                        },
                      );
                    }
                    return _HeroCard(snapshot: snapshot);
                  },
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── Quick stats row ──
              SliverToBoxAdapter(
                child: snapshotAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LoadingShimmer(height: 80),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (snapshot) {
                    if (snapshot == null) return const SizedBox.shrink();
                    return _QuickStatsRow(snapshot: snapshot);
                  },
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── 14-day balance curve ──
              SliverToBoxAdapter(
                child: snapshotAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LoadingShimmer(height: 180),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (snapshot) {
                    if (snapshot == null ||
                        snapshot.balanceCurve14d.isEmpty) {
                      return const SizedBox.shrink();
                    }
                    return _BalanceCurveCard(curve: snapshot.balanceCurve14d);
                  },
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── Spending breakdown ──
              SliverToBoxAdapter(
                child: breakdownAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LoadingShimmer(height: 130),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (breakdown) =>
                      _SpendingBreakdown(breakdown: breakdown),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 16)),

              // ── Recent transactions ──
              SliverToBoxAdapter(
                child: txAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 20),
                    child: LoadingShimmer(height: 200),
                  ),
                  error: (_, __) => const SizedBox.shrink(),
                  data: (txs) {
                    if (txs.isEmpty) return const SizedBox.shrink();
                    return _RecentTransactions(transactions: txs);
                  },
                ),
              ),

              // ── Add transaction button ──
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                  child: CMButton(
                    label: 'Add Cash Transaction',
                    onPressed: () => _showAddTransactionSheet(context),
                    outline: true,
                    icon: Icons.add_rounded,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddTransactionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceCard,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _AddTransactionSheet(
        onSaved: () {
          ref.invalidate(latestSnapshotProvider);
          ref.invalidate(recentTransactionsProvider);
          ref.invalidate(weeklyBreakdownProvider);
        },
      ),
    );
  }
}

// ── Hero Card ─────────────────────────────────────────────────────────────

class _HeroCard extends StatelessWidget {
  final FinancialSnapshot snapshot;
  const _HeroCard({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppTheme.surfaceCard,
              AppTheme.surfaceElevated,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: SPDDisplay(
                spd: snapshot.safeToSpendPerDay,
                survivalDays: snapshot.survivalDays,
              ),
            ),
            ResilienceScoreBadge(
              score: snapshot.resilienceScore,
              label: snapshot.resilienceLabel,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Quick Stats Row ───────────────────────────────────────────────────────

class _QuickStatsRow extends StatelessWidget {
  final FinancialSnapshot snapshot;
  const _QuickStatsRow({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _StatTile(
            label: 'Wallet',
            value: formatInr(snapshot.walletBalance),
            icon: Icons.account_balance_wallet_rounded,
            color: AppTheme.brand,
          ),
          const SizedBox(width: 10),
          _StatTile(
            label: 'Bills Due',
            value: formatInr(snapshot.upcomingBillsTotal),
            icon: Icons.receipt_long_rounded,
            color: AppTheme.warning,
          ),
          const SizedBox(width: 10),
          _StatTile(
            label: 'Daily Avg',
            value: formatInr(snapshot.avgDailyExpense),
            icon: Icons.trending_down_rounded,
            color: AppTheme.info,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppTheme.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 8),
            Text(value,
                style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.textPrimary)),
            Text(label,
                style: const TextStyle(
                    fontSize: 11, color: AppTheme.textMuted)),
          ],
        ),
      ),
    );
  }
}

// ── Balance Curve Chart ───────────────────────────────────────────────────

class _BalanceCurveCard extends StatelessWidget {
  final List<Map<String, dynamic>> curve;
  const _BalanceCurveCard({required this.curve});

  @override
  Widget build(BuildContext context) {
    final spots = curve.asMap().entries.map((e) {
      final balance = (e.value['balance'] as num?)?.toDouble() ?? 0;
      return FlSpot(e.key.toDouble(), balance);
    }).toList();

    final maxY = spots.map((s) => s.y).reduce((a, b) => a > b ? a : b);
    final minY = spots.map((s) => s.y).reduce((a, b) => a < b ? a : b);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: CMCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('14-Day Balance Curve',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppTheme.textPrimary)),
                const Spacer(),
                TrendBadge(trend: 'stable'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 120,
              child: LineChart(
                LineChartData(
                  minY: minY * 0.9,
                  maxY: maxY * 1.1,
                  lineTouchData: const LineTouchData(enabled: false),
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppTheme.border, strokeWidth: 0.5),
                  ),
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: AppTheme.brand,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: AppTheme.brand.withOpacity(0.08),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Spending Breakdown ────────────────────────────────────────────────────

class _SpendingBreakdown extends StatelessWidget {
  final Map<String, double> breakdown;
  const _SpendingBreakdown({required this.breakdown});

  @override
  Widget build(BuildContext context) {
    final total = breakdown.values.fold(0.0, (a, b) => a + b);
    if (total == 0) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: CMCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('This Week',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 14),
            Row(
              children: [
                _BreakdownBar(
                  label: 'Needs',
                  amount: breakdown['needs'] ?? 0,
                  total: total,
                  color: AppTheme.info,
                ),
                const SizedBox(width: 10),
                _BreakdownBar(
                  label: 'Wants',
                  amount: breakdown['wants'] ?? 0,
                  total: total,
                  color: AppTheme.warning,
                ),
                const SizedBox(width: 10),
                _BreakdownBar(
                  label: 'Savings',
                  amount: breakdown['savings'] ?? 0,
                  total: total,
                  color: AppTheme.success,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownBar extends StatelessWidget {
  final String label;
  final double amount;
  final double total;
  final Color color;

  const _BreakdownBar({
    required this.label,
    required this.amount,
    required this.total,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final pct = total > 0 ? (amount / total) : 0.0;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
              const TextStyle(fontSize: 11, color: AppTheme.textMuted)),
          const SizedBox(height: 4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pct,
              minHeight: 6,
              backgroundColor: AppTheme.border,
              valueColor: AlwaysStoppedAnimation(color),
            ),
          ),
          const SizedBox(height: 4),
          Text(formatInr(amount),
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: color)),
        ],
      ),
    );
  }
}

// ── Recent Transactions ───────────────────────────────────────────────────

class _RecentTransactions extends StatelessWidget {
  final List<TransactionModel> transactions;
  const _RecentTransactions({required this.transactions});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: CMCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Recent',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppTheme.textPrimary)),
            const SizedBox(height: 12),
            ...transactions.map((tx) => _TxRow(tx: tx)),
          ],
        ),
      ),
    );
  }
}

class _TxRow extends StatelessWidget {
  final TransactionModel tx;
  const _TxRow({required this.tx});

  @override
  Widget build(BuildContext context) {
    final isCredit = tx.type == 'credit';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isCredit
                  ? AppTheme.success.withOpacity(0.1)
                  : AppTheme.danger.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isCredit ? Icons.add_rounded : Icons.remove_rounded,
              color: isCredit ? AppTheme.success : AppTheme.danger,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.merchant ?? tx.categorySub ?? tx.categoryTop,
                  style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                      color: AppTheme.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(tx.categoryTop,
                    style: const TextStyle(
                        fontSize: 11, color: AppTheme.textMuted)),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : '-'}${formatInr(tx.amount)}',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 14,
              color: isCredit ? AppTheme.success : AppTheme.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

// ── No Data Card ──────────────────────────────────────────────────────────

class _NoDataCard extends StatelessWidget {
  final VoidCallback onImport;
  const _NoDataCard({required this.onImport});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: CMCard(
        child: Column(
          children: [
            const Icon(Icons.sms_rounded, size: 40, color: AppTheme.brand),
            const SizedBox(height: 12),
            const Text(
              'No data yet',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 6),
            const Text(
              'Import your last 30 days of bank SMS to get started instantly.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            CMButton(
              label: 'Import Bank SMS',
              onPressed: onImport,
              icon: Icons.download_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

// ── Add Transaction Sheet ─────────────────────────────────────────────────

class _AddTransactionSheet extends ConsumerStatefulWidget {
  final VoidCallback onSaved;
  const _AddTransactionSheet({required this.onSaved});

  @override
  ConsumerState<_AddTransactionSheet> createState() =>
      _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<_AddTransactionSheet> {
  String _type = 'debit';
  final _amountController = TextEditingController();
  final _merchantController = TextEditingController();
  String _category = 'wants';
  bool _saving = false;

  @override
  void dispose() {
    _amountController.dispose();
    _merchantController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final amount = double.tryParse(_amountController.text);
    if (amount == null) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(transactionRepoProvider);
      await repo.addManual(
        type: _type,
        amount: amount,
        categoryTop: _type == 'credit' ? 'income' : _category,
        merchant: _merchantController.text.trim().isEmpty
            ? null
            : _merchantController.text.trim(),
      );
      widget.onSaved();
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          top: 20,
          left: 20,
          right: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Add Transaction',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: AppTheme.textPrimary)),
          const SizedBox(height: 20),

          // Type toggle
          Row(
            children: [
              _TypeButton(
                label: 'Expense',
                active: _type == 'debit',
                color: AppTheme.danger,
                onTap: () => setState(() => _type = 'debit'),
              ),
              const SizedBox(width: 10),
              _TypeButton(
                label: 'Income',
                active: _type == 'credit',
                color: AppTheme.success,
                onTap: () => setState(() => _type = 'credit'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          TextField(
            controller: _amountController,
            keyboardType: TextInputType.number,
            autofocus: true,
            decoration: const InputDecoration(
                labelText: 'Amount', prefixText: '₹ '),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _merchantController,
            decoration: const InputDecoration(
                labelText: 'Merchant / Description (optional)'),
          ),
          if (_type == 'debit') ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _category,
              dropdownColor: AppTheme.surfaceElevated,
              decoration:
              const InputDecoration(labelText: 'Category'),
              items: const [
                DropdownMenuItem(value: 'needs', child: Text('Needs')),
                DropdownMenuItem(value: 'wants', child: Text('Wants')),
                DropdownMenuItem(value: 'savings', child: Text('Savings')),
              ],
              onChanged: (v) => setState(() => _category = v!),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: CMButton(
                label: 'Save', onPressed: _save, loading: _saving),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class _TypeButton extends StatelessWidget {
  final String label;
  final bool active;
  final Color color;
  final VoidCallback onTap;

  const _TypeButton({
    required this.label,
    required this.active,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: active ? color.withOpacity(0.15) : AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: active ? color : AppTheme.border),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
                color: active ? color : AppTheme.textMuted,
                fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}