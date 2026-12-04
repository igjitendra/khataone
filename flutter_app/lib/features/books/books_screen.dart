import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class BooksScreen extends ConsumerWidget {
  const BooksScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final expensesAsync = ref.watch(expensesProvider);
    final closings = ref.watch(dayClosingsProvider).valueOrNull ?? [];

    final salesTotal = invoices
        .where((i) => i.docType == 'invoice')
        .fold(0.0, (a, b) => a + b.grandTotal);
    final taxCollected = invoices
        .where((i) => i.docType == 'invoice')
        .fold(0.0, (a, b) => a + b.taxTotal);
    final cashCollected = invoices
        .where((i) => i.docType == 'invoice' && i.paymentModes.contains('cash'))
        .fold(0.0, (a, b) => a + b.paidAmount);

    return Scaffold(
      appBar: AppBar(title: Text(s.books)),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => _showAddExpenseDialog(context, ref),
        icon: const Icon(Icons.add),
        label: Text(s.isHi ? 'खर्च जोड़ें' : 'Add Expense'),
      ),
      body: expensesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (expenses) {
          final totalExp = expenses.fold(0.0, (a, b) => a + b.amount);
          final netSummary = salesTotal - taxCollected - totalExp;

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
            children: [
              // Quick Shortcut Pills to Day Book, Cash & Bank, Reports
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ActionChip(
                    avatar: const Icon(Icons.menu_book_outlined, size: 17),
                    label: Text(s.isHi ? 'रोज़नामचा (Day Book)' : 'Day Book'),
                    onPressed: () => context.push('/day-book'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.account_balance_outlined, size: 17),
                    label: Text(s.isHi ? 'कैश व बैंक' : 'Cash & bank'),
                    onPressed: () => context.push('/cash-bank'),
                  ),
                  ActionChip(
                    avatar: const Icon(Icons.trending_up_rounded, size: 17),
                    label: Text(s.isHi ? 'रिपोर्ट्स' : 'Reports'),
                    onPressed: () => context.push('/reports'),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // P&L & Tax Summary
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.isHi
                            ? 'व्यापार सारांश (P&L व टैक्स)'
                            : 'Business Summary (P&L & Tax)',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Divider(),
                      _BookRow(
                        s.isHi ? 'कुल बिक्री' : 'Gross Sales',
                        '$symbol${salesTotal.toStringAsFixed(2)}',
                      ),
                      _BookRow(
                        s.isHi ? 'एकत्रित टैक्स (GST/VAT)' : 'Tax Collected',
                        '$symbol${taxCollected.toStringAsFixed(2)}',
                      ),
                      _BookRow(
                        s.isHi ? 'कुल खर्च' : 'Total Expenses',
                        '-$symbol${totalExp.toStringAsFixed(2)}',
                      ),
                      const Divider(),
                      _BookRow(
                        s.isHi
                            ? 'नेट बिक्री (खर्च व टैक्स घटाकर)'
                            : 'Net (Excl. Tax & Expenses)',
                        '$symbol${netSummary.toStringAsFixed(2)}',
                        bold: true,
                        valueColor: netSummary >= 0
                            ? KhataColors.emerald
                            : KhataColors.danger,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),

              // Close Day Drawer Card
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0x1F1D254C),
                    child: Icon(Icons.lock_clock, color: KhataColors.brandNavy),
                  ),
                  title: Text(
                    s.closeDay,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${s.isHi ? 'अपेक्षित नकद (Cash Sales)' : 'Expected Cash In Drawer'}: $symbol${cashCollected.toStringAsFixed(2)}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: biz == null
                        ? null
                        : () => _showCloseDayDialog(
                            context,
                            ref,
                            biz.id,
                            symbol,
                            cashCollected,
                          ),
                    child: Text(s.isHi ? 'मिलान करें' : 'Reconcile'),
                  ),
                ),
              ),

              if (closings.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  '${s.isHi ? 'पिछले डे क्लोज़िंग' : 'Recent Day Closings'} (${closings.length})',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                for (final c in closings.take(5))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Icon(
                          c.difference.abs() < 0.01
                              ? Icons.check_circle_outline
                              : Icons.warning_amber_rounded,
                          color: c.difference.abs() < 0.01
                              ? KhataColors.emerald
                              : KhataColors.amber,
                        ),
                        title: Text(
                          'Closed ${c.closingDate}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Expected: $symbol${c.expectedCash.toStringAsFixed(0)} • Counted: $symbol${c.countedCash.toStringAsFixed(0)}',
                        ),
                        trailing: Text(
                          'Diff: ${c.difference >= 0 ? '+' : ''}$symbol${c.difference.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: c.difference.abs() < 0.01
                                ? KhataColors.emerald
                                : KhataColors.amber,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],

              const SizedBox(height: 16),
              Text(
                '${s.isHi ? 'खर्च रजिस्टर' : 'Expenses'} (${expenses.length})',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (expenses.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: Text('No expenses recorded yet.')),
                  ),
                )
              else
                for (final e in expenses)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          e.category,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${DateFormat('dd MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(e.createdAt))}'
                          '${e.note.isNotEmpty ? ' • ${e.note}' : ''}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '-$symbol${e.amount.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: KhataColors.danger,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                size: 20,
                              ),
                              onPressed: () async {
                                await ref
                                    .read(khataDbProvider)
                                    .deleteExpense(e.id);
                                ref.invalidate(expensesProvider);
                                ref.invalidate(recycleBinProvider);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showAddExpenseDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final catCtrl = TextEditingController(text: 'Shop Rent');
    final amtCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    String mode = 'cash';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Expense'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: catCtrl,
                decoration: const InputDecoration(labelText: 'Category *'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(labelText: 'Amount *'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: mode,
                decoration: const InputDecoration(labelText: 'Mode'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI / Bank')),
                ],
                onChanged: (v) => setState(() => mode = v ?? 'cash'),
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
                if (catCtrl.text.trim().isEmpty || amt <= 0) return;
                await ref
                    .read(expensesProvider.notifier)
                    .addExpense(
                      catCtrl.text.trim(),
                      amt,
                      mode,
                      noteCtrl.text.trim(),
                    );
                ref.invalidate(activityLogsProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showCloseDayDialog(
    BuildContext context,
    WidgetRef ref,
    String businessId,
    String symbol,
    double expectedCash,
  ) async {
    final countedCtrl = TextEditingController(
      text: expectedCash.toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final counted = double.tryParse(countedCtrl.text) ?? 0;
          final diff = counted - expectedCash;
          return AlertDialog(
            title: const Text('Close Day — Cash Drawer'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _BookRow(
                  'Expected Cash',
                  '$symbol${expectedCash.toStringAsFixed(2)}',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: countedCtrl,
                  onChanged: (_) => setState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Counted Cash ($symbol)',
                  ),
                ),
                const SizedBox(height: 10),
                _BookRow(
                  'Difference',
                  '$symbol${diff.toStringAsFixed(2)}',
                  bold: true,
                  valueColor: diff.abs() < 0.01
                      ? KhataColors.emerald
                      : KhataColors.amber,
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Close'),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                ),
                onPressed: () async {
                  await ref
                      .read(khataDbProvider)
                      .saveDayClosing(
                        businessId: businessId,
                        closingDate: DateFormat(
                          'yyyy-MM-dd',
                        ).format(DateTime.now()),
                        expectedCash: expectedCash,
                        countedCash: counted,
                      );
                  ref.invalidate(dayClosingsProvider);
                  ref.invalidate(activityLogsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Day closing saved & reconciled locally.'),
                      ),
                    );
                  }
                },
                child: const Text('Confirm'),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BookRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  const _BookRow(this.label, this.value, {this.bold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
