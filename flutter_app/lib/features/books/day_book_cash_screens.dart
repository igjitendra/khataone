import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class _DayEntry {
  final String kind; // 'sale' | 'expense' | 'purchase' | 'bank'
  final String title;
  final String subtitle;
  final double amount;
  final bool isIn;
  final int timestamp;

  const _DayEntry({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.amount,
    required this.isIn,
    required this.timestamp,
  });
}

/// Chronological Daily Cash & Ledger Register (`Day Book`).
class DayBookScreen extends ConsumerStatefulWidget {
  const DayBookScreen({super.key});

  @override
  ConsumerState<DayBookScreen> createState() => _DayBookScreenState();
}

class _DayBookScreenState extends ConsumerState<DayBookScreen> {
  DateTime _date = DateTime.now();
  String _filter = 'all'; // all | sale | expense | purchase | bank

  bool _sameDay(int ms) {
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return dt.year == _date.year &&
        dt.month == _date.month &&
        dt.day == _date.day;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final expenses = ref.watch(expensesProvider).valueOrNull ?? [];
    final pos = ref.watch(purchaseOrdersProvider).valueOrNull ?? [];
    final bankTxs = ref.watch(bankTransactionsProvider).valueOrNull ?? [];

    final entries = <_DayEntry>[
      for (final inv in invoices)
        if (_sameDay(inv.createdAt) &&
            (inv.docType == 'invoice' || inv.docType == 'return'))
          _DayEntry(
            kind: 'sale',
            title: '${inv.billNo} • ${inv.partyName}',
            subtitle:
                '${inv.docType.toUpperCase()} • ${inv.paymentModes.toUpperCase()} (${inv.status})',
            amount: inv.docType == 'return' ? inv.grandTotal : inv.paidAmount,
            isIn: inv.docType != 'return',
            timestamp: inv.createdAt,
          ),
      for (final e in expenses)
        if (_sameDay(e.createdAt))
          _DayEntry(
            kind: 'expense',
            title: e.category,
            subtitle:
                'Expense (${e.mode.toUpperCase()})${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
            amount: e.amount,
            isIn: false,
            timestamp: e.createdAt,
          ),
      for (final po in pos)
        if (_sameDay(po.createdAt) && po.paidAmount > 0)
          _DayEntry(
            kind: 'purchase',
            title: '${po.poNumber} • ${po.supplierName}',
            subtitle: 'Purchase payment',
            amount: po.paidAmount,
            isIn: false,
            timestamp: po.createdAt,
          ),
      for (final tx in bankTxs)
        if (_sameDay(tx.createdAt) && (tx.txType == 'in' || tx.txType == 'out'))
          _DayEntry(
            kind: 'bank',
            title: tx.note.isEmpty
                ? 'Cash / Bank ${tx.txType.toUpperCase()}'
                : tx.note,
            subtitle: tx.mode.toUpperCase(),
            amount: tx.amount,
            isIn: tx.txType == 'in',
            timestamp: tx.createdAt,
          ),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));

    final filtered = _filter == 'all'
        ? entries
        : entries.where((e) => e.kind == _filter).toList();

    final totalIn = entries
        .where((e) => e.isIn)
        .fold<double>(0, (a, b) => a + b.amount);
    final totalOut = entries
        .where((e) => !e.isIn)
        .fold<double>(0, (a, b) => a + b.amount);
    final net = totalIn - totalOut;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'रोज़नामचा (Day Book)' : 'Day Book',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: s.books,
            onPressed: () => context.push('/books'),
            icon: const Icon(Icons.balance_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(
                        () => _date = _date.subtract(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2035),
                          );
                          if (picked != null) setState(() => _date = picked);
                        },
                        child: Text(
                          DateFormat('EEE, dd MMM yyyy').format(_date),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(
                        () => _date = _date.add(const Duration(days: 1)),
                      ),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                _DayStatCard(
                  label: s.isHi ? 'आवक (In)' : 'Money In',
                  value: '$symbol${totalIn.toStringAsFixed(0)}',
                  color: KhataColors.emerald,
                ),
                const SizedBox(width: 8),
                _DayStatCard(
                  label: s.isHi ? 'जावक (Out)' : 'Money Out',
                  value: '$symbol${totalOut.toStringAsFixed(0)}',
                  color: KhataColors.accentCoral,
                ),
                const SizedBox(width: 8),
                _DayStatCard(
                  label: s.isHi ? 'नेट (Net)' : 'Net Cash',
                  value: '$symbol${net.toStringAsFixed(0)}',
                  color: net >= 0
                      ? KhataColors.brandIndigo
                      : KhataColors.danger,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final f in const [
                  ('all', 'All'),
                  ('sale', 'Sales'),
                  ('expense', 'Expenses'),
                  ('purchase', 'Purchases'),
                  ('bank', 'Cash/Bank'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(f.$2),
                      selected: _filter == f.$1,
                      onSelected: (_) => setState(() => _filter = f.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Text(
                      s.isHi
                          ? 'इस तारीख़ में कोई लेनदेन नहीं है।'
                          : 'No transactions on this date.',
                      style: const TextStyle(color: KhataColors.mutedSlate),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final e = filtered[idx];
                      final tm = DateFormat('hh:mm a').format(
                        DateTime.fromMillisecondsSinceEpoch(e.timestamp),
                      );
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor:
                                (e.isIn
                                        ? KhataColors.emerald
                                        : KhataColors.accentCoral)
                                    .withOpacity(0.14),
                            child: Icon(
                              e.isIn
                                  ? Icons.south_west_rounded
                                  : Icons.north_east_rounded,
                              color: e.isIn
                                  ? KhataColors.emerald
                                  : KhataColors.accentCoral,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            e.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Text(
                            '${e.subtitle} • $tm',
                            style: const TextStyle(fontSize: 12),
                          ),
                          trailing: Text(
                            '${e.isIn ? '+' : '-'}$symbol${e.amount.toStringAsFixed(2)}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: e.isIn
                                  ? KhataColors.emerald
                                  : KhataColors.accentCoral,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _DayStatCard extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _DayStatCard({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: KhataColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Offline Cash in Hand, Bank Accounts, UPI Wallets & Contra Transfers.
class CashBankScreen extends ConsumerWidget {
  const CashBankScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final accountsAsync = ref.watch(bankAccountsProvider);
    final txs = ref.watch(bankTransactionsProvider).valueOrNull ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'कैश व बैंक खाते (Cash & bank)' : 'Cash & bank',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => _showAddAccountDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(s.isHi ? 'नया खाता जोड़ें' : 'Add Account'),
      ),
      body: accountsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (accounts) {
          final totalBal = accounts.fold<double>(
            0,
            (sum, a) => sum + a.currentBalance,
          );
          final accountNames = {for (final a in accounts) a.id: a.name};

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.isHi
                          ? 'कुल कैश व बैंक बैलेंस'
                          : 'Total Cash & Bank Balance',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.82),
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$symbol${totalBal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: accounts.isEmpty
                                ? null
                                : () => _showRecordTxDialog(
                                    context,
                                    ref,
                                    symbol,
                                    accounts,
                                    'in',
                                  ),
                            icon: const Icon(
                              Icons.south_west_rounded,
                              size: 17,
                            ),
                            label: Text(s.isHi ? 'जमा (In)' : 'Add Money'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: accounts.isEmpty
                                ? null
                                : () => _showRecordTxDialog(
                                    context,
                                    ref,
                                    symbol,
                                    accounts,
                                    'out',
                                  ),
                            icon: const Icon(
                              Icons.north_east_rounded,
                              size: 17,
                            ),
                            label: Text(s.isHi ? 'निकासी (Out)' : 'Withdraw'),
                          ),
                        ),
                      ],
                    ),
                    if (accounts.length >= 2) ...[
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(
                              color: Colors.white.withOpacity(0.45),
                            ),
                          ),
                          onPressed: () => _showTransferDialog(
                            context,
                            ref,
                            symbol,
                            accounts,
                          ),
                          icon: const Icon(Icons.swap_horiz_rounded, size: 18),
                          label: Text(
                            s.isHi
                                ? 'खातों के बीच ट्रांसफर (Contra)'
                                : 'Transfer Between Accounts',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                '${s.isHi ? 'खाते' : 'Accounts'} (${accounts.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final acc in accounts) ...[
                Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: Icon(
                        acc.kind == 'cash'
                            ? Icons.payments_outlined
                            : (acc.kind == 'upi'
                                  ? Icons.qr_code_2_rounded
                                  : Icons.account_balance_outlined),
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      acc.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      acc.accountNo.isNotEmpty
                          ? '${acc.kind.toUpperCase()} • ${acc.accountNo}'
                          : acc.kind.toUpperCase(),
                    ),
                    trailing: Text(
                      '$symbol${acc.currentBalance.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: acc.currentBalance >= 0
                            ? KhataColors.emerald
                            : KhataColors.danger,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 12),
              Text(
                '${s.isHi ? 'हालिया एंट्री' : 'Recent Transactions'} (${txs.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (txs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No cash/bank entries yet.'),
                  ),
                )
              else
                for (final t in txs.take(30)) ...[
                  Card(
                    child: ListTile(
                      leading: Icon(
                        t.txType == 'in' || t.txType == 'transfer_in'
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        color: t.txType == 'in' || t.txType == 'transfer_in'
                            ? KhataColors.emerald
                            : KhataColors.accentCoral,
                      ),
                      title: Text(
                        accountNames[t.accountId] ?? 'Account',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${DateFormat('dd MMM, hh:mm a').format(DateTime.fromMillisecondsSinceEpoch(t.createdAt))}'
                        '${t.note.isNotEmpty ? ' • ${t.note}' : ''}',
                      ),
                      trailing: Text(
                        '${t.txType == 'in' || t.txType == 'transfer_in' ? '+' : '-'}$symbol${t.amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: t.txType == 'in' || t.txType == 'transfer_in'
                              ? KhataColors.emerald
                              : KhataColors.accentCoral,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddAccountDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    final accNoCtrl = TextEditingController();
    final ifscCtrl = TextEditingController();
    final openCtrl = TextEditingController(text: '0');
    String kind = 'bank';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Cash / Bank Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Account / Bank Name *',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: kind,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: const [
                    DropdownMenuItem(
                      value: 'bank',
                      child: Text('Bank Account'),
                    ),
                    DropdownMenuItem(value: 'upi', child: Text('UPI / Wallet')),
                    DropdownMenuItem(value: 'cash', child: Text('Cash Drawer')),
                  ],
                  onChanged: (v) => setState(() => kind = v ?? 'bank'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: accNoCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Account No / UPI ID (Optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ifscCtrl,
                  decoration: const InputDecoration(
                    labelText: 'IFSC / Branch (Optional)',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: openCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Opening Balance',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final biz = await ref.read(businessProvider.future);
                await ref
                    .read(bankAccountsProvider.notifier)
                    .saveAccount(
                      BankAccount(
                        id: '',
                        businessId: biz.id,
                        name: nameCtrl.text.trim(),
                        kind: kind,
                        accountNo: accNoCtrl.text.trim(),
                        ifsc: ifscCtrl.text.trim().toUpperCase(),
                        openingBalance: double.tryParse(openCtrl.text) ?? 0,
                        currentBalance: double.tryParse(openCtrl.text) ?? 0,
                        createdAt: DateTime.now().millisecondsSinceEpoch,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showRecordTxDialog(
    BuildContext context,
    WidgetRef ref,
    String symbol,
    List<BankAccount> accounts,
    String txType,
  ) async {
    String selectedId = accounts.first.id;
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(txType == 'in' ? 'Deposit / Money In' : 'Withdraw / Out'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedId,
                decoration: const InputDecoration(labelText: 'Account'),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => selectedId = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Amount ($symbol) *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note (Optional)'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text) ?? 0;
                if (amt <= 0) return;
                final acc = accounts.firstWhere((e) => e.id == selectedId);
                await ref
                    .read(bankAccountsProvider.notifier)
                    .recordTx(
                      accountId: selectedId,
                      txType: txType,
                      amount: amt,
                      mode: acc.kind,
                      note: noteCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showTransferDialog(
    BuildContext context,
    WidgetRef ref,
    String symbol,
    List<BankAccount> accounts,
  ) async {
    String fromId = accounts.first.id;
    String toId = accounts[1].id;
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Contra Transfer'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: fromId,
                decoration: const InputDecoration(labelText: 'From Account'),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => fromId = v);
                },
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: toId,
                decoration: const InputDecoration(labelText: 'To Account'),
                items: [
                  for (final a in accounts)
                    DropdownMenuItem(value: a.id, child: Text(a.name)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => toId = v);
                },
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Amount ($symbol) *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text) ?? 0;
                if (amt <= 0 || fromId == toId) return;
                await ref
                    .read(bankAccountsProvider.notifier)
                    .transfer(
                      fromAccountId: fromId,
                      toAccountId: toId,
                      amount: amt,
                      note: noteCtrl.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Transfer'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Unified Offline Reports Hub (Sales & Profit, Stock & Parties, Tax/GST/ZATCA).
class ReportsHubScreen extends ConsumerStatefulWidget {
  const ReportsHubScreen({super.key});

  @override
  ConsumerState<ReportsHubScreen> createState() => _ReportsHubScreenState();
}

class _ReportsHubScreenState extends ConsumerState<ReportsHubScreen> {
  String _period = '30d'; // today | 7d | 30d | all

  int _cutoffMs() {
    final now = DateTime.now();
    switch (_period) {
      case 'today':
        return DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
      case '7d':
        return now.subtract(const Duration(days: 7)).millisecondsSinceEpoch;
      case '30d':
        return now.subtract(const Duration(days: 30)).millisecondsSinceEpoch;
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final expenses = ref.watch(expensesProvider).valueOrNull ?? [];

    final cutoff = _cutoffMs();
    final salesInvs = invoices
        .where((i) => i.docType == 'invoice' && i.createdAt >= cutoff)
        .toList();
    final periodExpenses = expenses
        .where((e) => e.createdAt >= cutoff)
        .toList();

    final grossSales = salesInvs.fold<double>(0, (a, b) => a + b.grandTotal);
    final taxCollected = salesInvs.fold<double>(0, (a, b) => a + b.taxTotal);
    final totalExpenses = periodExpenses.fold<double>(
      0,
      (a, b) => a + b.amount,
    );

    final costByName = {for (final p in products) p.name: p.costPrice};
    double cogs = 0;
    final prodSales = <String, ({double qty, double revenue})>{};
    for (final inv in salesInvs) {
      for (final li in inv.items) {
        final unitCost = costByName[li.name] ?? (li.unitPrice * 0.8);
        cogs += unitCost * li.qty;
        final prev = prodSales[li.name] ?? (qty: 0.0, revenue: 0.0);
        prodSales[li.name] = (
          qty: prev.qty + li.qty,
          revenue: prev.revenue + li.lineTotal,
        );
      }
    }
    final topSellers = prodSales.entries.toList()
      ..sort((a, b) => b.value.revenue.compareTo(a.value.revenue));
    final netProfit = grossSales - taxCollected - cogs - totalExpenses;

    final stockCostValue = products.fold<double>(
      0,
      (sum, p) => sum + (p.stockQty.clamp(0, 1e9) * p.costPrice),
    );
    final stockRetailValue = products.fold<double>(
      0,
      (sum, p) => sum + (p.stockQty.clamp(0, 1e9) * p.sellPrice),
    );
    final totalReceivable = parties
        .where((p) => p.kind == 'customer' && p.balance > 0)
        .fold<double>(0, (a, b) => a + b.balance);
    final totalPayable = parties
        .where((p) => p.kind == 'supplier' && p.balance > 0)
        .fold<double>(0, (a, b) => a + b.balance);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'व्यापार रिपोर्ट्स (Reports)' : 'Business Reports',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            IconButton(
              tooltip: 'Export GST CSV',
              onPressed: biz == null
                  ? null
                  : () async {
                      final path = await ref
                          .read(khataDbProvider)
                          .exportGstReportCsv(biz.id);
                      await Share.shareXFiles([
                        XFile(path),
                      ], text: 'KhataOne GST Report CSV');
                    },
              icon: const Icon(Icons.download_outlined),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: s.isHi ? 'बिक्री व मुनाफ़ा' : 'Sales & Profit'),
              Tab(text: s.isHi ? 'स्टॉक व खाता' : 'Stock & Dues'),
              Tab(text: s.isHi ? 'GST / टैक्स' : 'GST & Tax'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Sales & Profit
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    for (final p in const [
                      ('today', 'Today'),
                      ('7d', '7 Days'),
                      ('30d', '30 Days'),
                      ('all', 'All Time'),
                    ])
                      ChoiceChip(
                        label: Text(p.$2),
                        selected: _period == p.$1,
                        onSelected: (_) => setState(() => _period = p.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Card(
                  color: KhataColors.brandNavy,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isHi
                              ? 'अनुमानित नेट मुनाफ़ा'
                              : 'Estimated Net Profit',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.8),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$symbol${netProfit.toStringAsFixed(2)}',
                          style: TextStyle(
                            color: netProfit >= 0
                                ? KhataColors.emeraldBright
                                : KhataColors.accentCoral,
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Bills: ${salesInvs.length} • Gross Sales: $symbol${grossSales.toStringAsFixed(0)}',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.85),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        _RptRow(
                          'Gross Sales',
                          '$symbol${grossSales.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          'Tax Collected',
                          '-$symbol${taxCollected.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          'Est. Cost of Goods (COGS)',
                          '-$symbol${cogs.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          'Expenses',
                          '-$symbol${totalExpenses.toStringAsFixed(2)}',
                        ),
                        const Divider(),
                        _RptRow(
                          'Net Profit',
                          '$symbol${netProfit.toStringAsFixed(2)}',
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  s.isHi
                      ? 'सबसे ज़्यादा बिकने वाले आइटम'
                      : 'Top Selling Products',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                if (topSellers.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Text('No sales in this period yet.'),
                    ),
                  )
                else
                  for (final e in topSellers.take(8))
                    Card(
                      child: ListTile(
                        title: Text(
                          e.key,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Qty sold: ${e.value.qty.toStringAsFixed(1)}',
                        ),
                        trailing: Text(
                          '$symbol${e.value.revenue.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: KhataColors.brandIndigo,
                          ),
                        ),
                      ),
                    ),
              ],
            ),

            // Tab 2: Stock Valuation & Parties
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isHi ? 'इन्वेंटरी वैल्यूएशन' : 'Stock Valuation',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Divider(),
                        _RptRow('Total Products', '${products.length}'),
                        _RptRow(
                          'Stock Cost Value',
                          '$symbol${stockCostValue.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          'Stock Retail Value',
                          '$symbol${stockRetailValue.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          'Potential Margin',
                          '$symbol${(stockRetailValue - stockCostValue).toStringAsFixed(2)}',
                          bold: true,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isHi ? 'उधार खाता सारांश' : 'Parties Khata Summary',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Divider(),
                        _RptRow(
                          "Customers Receivable (You'll get)",
                          '$symbol${totalReceivable.toStringAsFixed(2)}',
                        ),
                        _RptRow(
                          "Suppliers Payable (You'll give)",
                          '$symbol${totalPayable.toStringAsFixed(2)}',
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Tab 3: GST / Tax Shortcut & Summary
            ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  child: ListTile(
                    onTap: () => context.push('/tax-reports'),
                    leading: const CircleAvatar(
                      backgroundColor: KhataColors.brandIndigo,
                      child: Icon(Icons.receipt_long, color: Colors.white),
                    ),
                    title: Text(
                      s.isHi
                          ? 'पूरा GST / HSN / ZATCA रिपोर्ट खोलें'
                          : 'Open Full GST, HSN & ZATCA Report',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'GSTR-1 / 3B slab breakdown, HSN summary, ZATCA QR & CSV export',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: ListTile(
                    onTap: () => context.push('/export-all'),
                    leading: const CircleAvatar(
                      backgroundColor: KhataColors.emerald,
                      child: Icon(Icons.table_view, color: Colors.white),
                    ),
                    title: const Text(
                      'Export All Spreadsheets (CA / Tally)',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: const Text(
                      'Download Sales, GST, Expenses, Parties & Stock CSVs',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _RptRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
