import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline Audit & Activity Log Screen.
class ActivityLogScreen extends ConsumerStatefulWidget {
  const ActivityLogScreen({super.key});

  @override
  ConsumerState<ActivityLogScreen> createState() => _ActivityLogScreenState();
}

class _ActivityLogScreenState extends ConsumerState<ActivityLogScreen> {
  String _category = 'all';
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  IconData _iconForCat(String c) {
    switch (c) {
      case 'sales':
        return Icons.receipt_long_outlined;
      case 'inventory':
        return Icons.inventory_2_outlined;
      case 'khata':
        return Icons.people_outline_rounded;
      case 'books':
        return Icons.account_balance_wallet_outlined;
      case 'staff':
        return Icons.badge_outlined;
      default:
        return Icons.history_rounded;
    }
  }

  Color _colorForCat(String c) {
    switch (c) {
      case 'sales':
        return KhataColors.emerald;
      case 'inventory':
        return KhataColors.brandIndigo;
      case 'khata':
        return KhataColors.amber;
      case 'books':
        return KhataColors.accentCoral;
      case 'staff':
        return const Color(0xFF8B5CF6);
      default:
        return KhataColors.mutedSlate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final logsAsync = ref.watch(activityLogsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'गतिविधि लॉग (Activity log)' : 'Activity log',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Export CSV',
            onPressed: biz == null
                ? null
                : () async {
                    final path = await ref
                        .read(khataDbProvider)
                        .exportActivityLogsCsv(biz.id);
                    await Share.shareXFiles([
                      XFile(path),
                    ], text: 'KhataOne Activity Log CSV');
                  },
            icon: const Icon(Icons.download_outlined),
          ),
          IconButton(
            tooltip: 'Clear logs',
            onPressed: biz == null
                ? null
                : () async {
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Clear Activity Log?'),
                        content: const Text(
                          'This clears audit log entries for the current shop.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(ctx, true),
                            child: const Text('Clear'),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await ref.read(khataDbProvider).clearActivityLogs(biz.id);
                      ref.invalidate(activityLogsProvider);
                    }
                  },
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: s.isHi ? 'लॉग खोजें...' : 'Search activity...',
                isDense: true,
              ),
            ),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                for (final c in const [
                  ('all', 'All'),
                  ('sales', 'Sales'),
                  ('inventory', 'Inventory'),
                  ('khata', 'Khata'),
                  ('books', 'Books'),
                  ('staff', 'Staff'),
                  ('settings', 'Settings'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(c.$2),
                      selected: _category == c.$1,
                      onSelected: (_) => setState(() => _category = c.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: logsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (logs) {
                final q = _searchCtrl.text.trim().toLowerCase();
                final filtered = logs.where((l) {
                  if (_category != 'all' && l.category != _category) {
                    return false;
                  }
                  if (q.isEmpty) return true;
                  return l.title.toLowerCase().contains(q) ||
                      l.detail.toLowerCase().contains(q);
                }).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Text(
                      s.isHi ? 'अभी कोई गतिविधि दर्ज नहीं है।' : 'No recorded activity yet. Bills, stock edits & payments appear here.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: KhataColors.mutedSlate),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final l = filtered[idx];
                    final col = _colorForCat(l.category);
                    final dt = DateFormat(
                      'dd MMM, hh:mm a',
                    ).format(DateTime.fromMillisecondsSinceEpoch(l.createdAt));
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: col.withOpacity(0.14),
                          child: Icon(_iconForCat(l.category), color: col),
                        ),
                        title: Text(
                          l.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${l.detail.isNotEmpty ? '${l.detail} • ' : ''}$dt • ${l.actor}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Offline Recycle Bin Screen with 1-tap Restore & Permanent Delete.
class RecycleBinScreen extends ConsumerStatefulWidget {
  const RecycleBinScreen({super.key});

  @override
  ConsumerState<RecycleBinScreen> createState() => _RecycleBinScreenState();
}

class _RecycleBinScreenState extends ConsumerState<RecycleBinScreen> {
  String _filter = 'all';

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final binAsync = ref.watch(recycleBinProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'रीसायकल बिन (Recycle bin)' : 'Recycle bin',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          binAsync.maybeWhen(
            data: (items) => items.isEmpty
                ? const SizedBox.shrink()
                : TextButton.icon(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('Empty Recycle Bin?'),
                          content: const Text(
                            'All deleted items in this shop will be permanently removed.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Cancel'),
                            ),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: KhataColors.danger,
                              ),
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Empty Bin'),
                            ),
                          ],
                        ),
                      );
                      if (ok == true) {
                        await ref.read(recycleBinProvider.notifier).emptyAll();
                      }
                    },
                    icon: const Icon(
                      Icons.delete_forever_outlined,
                      color: KhataColors.danger,
                    ),
                    label: const Text(
                      'Empty',
                      style: TextStyle(color: KhataColors.danger),
                    ),
                  ),
            orElse: () => const SizedBox.shrink(),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              children: [
                for (final f in const [
                  ('all', 'All'),
                  ('product', 'Products'),
                  ('party', 'Parties'),
                  ('invoice', 'Invoices'),
                  ('expense', 'Expenses'),
                  ('offer', 'Offers'),
                  ('staff', 'Staff'),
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
          Expanded(
            child: binAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (list) {
                final filtered = _filter == 'all'
                    ? list
                    : list.where((e) => e.entityType == _filter).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 56,
                            color: KhataColors.mutedSlate.withOpacity(0.55),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            s.isHi
                                ? 'रीसायकल बिन खाली है'
                                : 'Recycle bin is empty',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.isHi
                                ? 'डिलीट किए गए प्रोडक्ट, स्टाफ़ और ऑफ़र यहाँ से वापस पाए जा सकते हैं।'
                                : 'Deleted products, parties, invoices, offers & staff appear here for 1-tap restore.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: KhataColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    final dt = DateFormat('dd MMM, hh:mm a').format(
                      DateTime.fromMillisecondsSinceEpoch(item.deletedAt),
                    );
                    return Card(
                      child: ListTile(
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: KhataColors.danger.withOpacity(0.10),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Center(
                            child: Text(
                              item.entityType[0].toUpperCase(),
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: KhataColors.danger,
                              ),
                            ),
                          ),
                        ),
                        title: Text(
                          item.title,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${item.entityType.toUpperCase()} • ${item.subtitle} • $dt',
                          style: const TextStyle(fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FilledButton.tonal(
                              onPressed: () async {
                                await ref
                                    .read(recycleBinProvider.notifier)
                                    .restore(item.id);
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Restored ${item.title}'),
                                    ),
                                  );
                                }
                              },
                              child: Text(s.isHi ? 'वापस लाएँ' : 'Restore'),
                            ),
                            IconButton(
                              tooltip: 'Delete forever',
                              icon: const Icon(
                                Icons.close,
                                color: KhataColors.danger,
                              ),
                              onPressed: () => ref
                                  .read(recycleBinProvider.notifier)
                                  .purge(item.id),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Offline Smart Alerts & Notification Preferences Screen.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  DateTime? _parseExpiry(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return null;
    return DateTime.tryParse(s);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final pos = ref.watch(purchaseOrdersProvider).valueOrNull ?? [];
    final prefsAsync = ref.watch(notifPrefsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'सूचनाएँ व अलर्ट (Notifications)' : 'Notifications',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            tabs: [
              Tab(text: s.isHi ? 'दुकान अलर्ट' : 'Shop Alerts'),
              Tab(text: s.isHi ? 'अलर्ट सेटिंग्स' : 'Preferences'),
            ],
          ),
        ),
        body: prefsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (prefs) {
            final now = DateTime.now();
            final cutoff = now.add(Duration(days: prefs.expiryDays));
            final lowOrOut = prefs.lowStock
                ? products.where((p) => p.isLowStock || p.isOutOfStock).toList()
                : <ProductItem>[];
            final expiring = prefs.expiry
                ? products.where((p) {
                    final dt = _parseExpiry(p.expiryDate);
                    return dt != null && dt.isBefore(cutoff);
                  }).toList()
                : <ProductItem>[];
            final dueCustomers = prefs.dues
                ? parties
                      .where((p) => p.kind == 'customer' && p.balance > 0)
                      .toList()
                : <PartyAccount>[];
            final pendingPos = pos
                .where((po) => po.status != 'received')
                .toList();

            final hasAlerts =
                lowOrOut.isNotEmpty ||
                expiring.isNotEmpty ||
                dueCustomers.isNotEmpty ||
                pendingPos.isNotEmpty;

            return TabBarView(
              children: [
                // Tab 1: Live Offline Alerts
                !hasAlerts
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                size: 52,
                                color: KhataColors.emerald,
                              ),
                              const SizedBox(height: 10),
                              Text(
                                s.isHi
                                    ? 'सब कुछ ठीक है — कोई अलर्ट नहीं'
                                    : "You're all caught up!",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.isHi
                                    ? 'स्टॉक, एक्सपायरी व बकाया अलर्ट यहाँ दिखेंगे।'
                                    : 'Low stock, expiry dates, pending POs & customer dues will alert you here.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.all(14),
                        children: [
                          if (lowOrOut.isNotEmpty) ...[
                            _AlertHeader(
                              title: 'Low / Out of Stock (${lowOrOut.length})',
                              actionLabel: 'Review Stock',
                              onAction: () => context.push('/stocktake'),
                            ),
                            for (final p in lowOrOut)
                              Card(
                                child: ListTile(
                                  onTap: () => context.push('/stocktake'),
                                  leading: Icon(
                                    p.isOutOfStock
                                        ? Icons.error_outline
                                        : Icons.warning_amber_rounded,
                                    color: p.isOutOfStock
                                        ? KhataColors.danger
                                        : KhataColors.amber,
                                  ),
                                  title: Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Stock: ${p.stockQty} ${p.unit} (Alert <= ${p.lowStockAlert})',
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                          if (expiring.isNotEmpty) ...[
                            _AlertHeader(
                              title:
                                  'Expiring within ${prefs.expiryDays}d (${expiring.length})',
                              actionLabel: 'Check Expiry',
                              onAction: () => context.push('/stocktake'),
                            ),
                            for (final p in expiring)
                              Card(
                                child: ListTile(
                                  leading: const Icon(
                                    Icons.event_busy_outlined,
                                    color: KhataColors.danger,
                                  ),
                                  title: Text(
                                    p.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  subtitle: Text('Expiry: ${p.expiryDate}'),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                          if (dueCustomers.isNotEmpty) ...[
                            _AlertHeader(
                              title: 'Customer Dues (${dueCustomers.length})',
                              actionLabel: 'Collect',
                              onAction: () => context.push('/khata'),
                            ),
                            for (final c in dueCustomers)
                              Card(
                                child: ListTile(
                                  onTap: () => context.push('/khata'),
                                  leading: const Icon(
                                    Icons.payments_outlined,
                                    color: KhataColors.emerald,
                                  ),
                                  title: Text(
                                    c.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  trailing: Text(
                                    '$symbol${c.balance.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: KhataColors.emerald,
                                    ),
                                  ),
                                ),
                              ),
                            const SizedBox(height: 12),
                          ],
                          if (pendingPos.isNotEmpty) ...[
                            _AlertHeader(
                              title:
                                  'Pending Distributor Orders (${pendingPos.length})',
                              actionLabel: 'Receive',
                              onAction: () => context.push('/purchase-orders'),
                            ),
                            for (final po in pendingPos)
                              Card(
                                child: ListTile(
                                  onTap: () => context.push('/purchase-orders'),
                                  leading: const Icon(
                                    Icons.local_shipping_outlined,
                                    color: KhataColors.brandIndigo,
                                  ),
                                  title: Text(
                                    '${po.poNumber} • ${po.supplierName}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  trailing: Text(
                                    '$symbol${po.totalAmount.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ],
                      ),

                // Tab 2: Notification Preferences
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Card(
                      child: Column(
                        children: [
                          SwitchListTile(
                            title: const Text(
                              'Low & Out-of-Stock Alerts',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            value: prefs.lowStock,
                            onChanged: (v) => ref
                                .read(notifPrefsProvider.notifier)
                                .save(prefs.copyWith(lowStock: v)),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text(
                              'Expiry Date Alerts',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            value: prefs.expiry,
                            onChanged: (v) => ref
                                .read(notifPrefsProvider.notifier)
                                .save(prefs.copyWith(expiry: v)),
                          ),
                          if (prefs.expiry)
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: DropdownButtonFormField<int>(
                                value: prefs.expiryDays,
                                decoration: const InputDecoration(
                                  labelText: 'Alert days before expiry',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 7,
                                    child: Text('7 days'),
                                  ),
                                  DropdownMenuItem(
                                    value: 15,
                                    child: Text('15 days'),
                                  ),
                                  DropdownMenuItem(
                                    value: 30,
                                    child: Text('30 days'),
                                  ),
                                  DropdownMenuItem(
                                    value: 60,
                                    child: Text('60 days'),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    ref
                                        .read(notifPrefsProvider.notifier)
                                        .save(prefs.copyWith(expiryDays: v));
                                  }
                                },
                              ),
                            ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text(
                              'Customer Dues Reminders',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            value: prefs.dues,
                            onChanged: (v) => ref
                                .read(notifPrefsProvider.notifier)
                                .save(prefs.copyWith(dues: v)),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            title: const Text(
                              'Daily Close-Day Reminder',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                            value: prefs.closeDayReminder,
                            onChanged: (v) => ref
                                .read(notifPrefsProvider.notifier)
                                .save(prefs.copyWith(closeDayReminder: v)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AlertHeader extends StatelessWidget {
  final String title;
  final String actionLabel;
  final VoidCallback onAction;

  const _AlertHeader({
    required this.title,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
        ),
        TextButton(onPressed: onAction, child: Text(actionLabel)),
      ],
    );
  }
}
