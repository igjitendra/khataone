import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Customers & Suppliers (Khata) screen:
/// "You'll get" / "You'll give" summary cards, Search customers and suppliers,
/// segmented All customers / Suppliers toggle, and Add customer / Add new supplier flow.
class PartiesScreen extends ConsumerStatefulWidget {
  const PartiesScreen({super.key});

  @override
  ConsumerState<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends ConsumerState<PartiesScreen> {
  String _kind = 'customer'; // customer | supplier
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final partiesAsync = ref.watch(partiesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'ग्राहक व सप्लायर' : 'Customers & suppliers',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Material(
              color: KhataColors.brandIndigo,
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/party-form?kind=$_kind'),
                child: const SizedBox(
                  width: 38,
                  height: 38,
                  child: Icon(Icons.add, color: Colors.white, size: 21),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => context.push('/party-form?kind=$_kind'),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: Text(
          _kind == 'customer'
              ? (s.isHi ? 'ग्राहक जोड़ें' : 'Add customer')
              : (s.isHi ? 'सप्लायर जोड़ें' : 'Add new supplier'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: partiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (all) {
          final customers = all.where((p) => p.kind == 'customer').toList();
          final suppliers = all.where((p) => p.kind == 'supplier').toList();
          final youGet = customers
              .where((p) => p.balance > 0)
              .fold(0.0, (a, b) => a + b.balance);
          final youGive = suppliers
              .where((p) => p.balance > 0)
              .fold(0.0, (a, b) => a + b.balance);

          final q = _searchCtrl.text.trim().toLowerCase();
          final filtered = all.where((p) {
            if (p.kind != _kind) return false;
            if (q.isEmpty) return true;
            return p.name.toLowerCase().contains(q) ||
                p.phone.toLowerCase().contains(q) ||
                p.gstin.toLowerCase().contains(q);
          }).toList();

          return Column(
            children: [
              // You'll get / You'll give Summary Row
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: KhataColors.softEmerald(isDark),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.south_west_rounded,
                                      size: 14,
                                      color: KhataColors.emerald,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.isHi ? 'लेना है' : "You'll get",
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$symbol${youGet.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: youGet > 0
                                      ? KhataColors.emerald
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      color: KhataColors.softCoral(isDark),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.north_east_rounded,
                                      size: 14,
                                      color: KhataColors.accentCoral,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    s.isHi ? 'देना है' : "You'll give",
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '$symbol${youGive.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: youGive > 0
                                      ? KhataColors.accentCoral
                                      : null,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Segmented All customers / Suppliers Toggle
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? KhataColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isDark
                          ? KhataColors.darkBorder
                          : KhataColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _PartySegPill(
                          label: s.isHi
                              ? 'सभी ग्राहक (${customers.length})'
                              : 'All customers (${customers.length})',
                          active: _kind == 'customer',
                          onTap: () => setState(() => _kind = 'customer'),
                        ),
                      ),
                      Expanded(
                        child: _PartySegPill(
                          label: s.isHi
                              ? 'सप्लायर (${suppliers.length})'
                              : 'Suppliers (${suppliers.length})',
                          active: _kind == 'supplier',
                          onTap: () => setState(() => _kind = 'supplier'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Search Bar ("Search customers and suppliers")
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: s.isHi
                        ? 'ग्राहक या सप्लायर खोजें'
                        : 'Search customers and suppliers',
                    prefixIcon: const Icon(Icons.search, size: 20),
                    suffixIcon: _searchCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(24),
                      borderSide: BorderSide(
                        color: isDark
                            ? KhataColors.darkBorder
                            : KhataColors.lightBorder,
                      ),
                    ),
                  ),
                ),
              ),

              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 32,
                                backgroundColor: KhataColors.softIndigo(isDark),
                                child: const Icon(
                                  Icons.people_outline,
                                  size: 30,
                                  color: KhataColors.brandIndigo,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _kind == 'customer'
                                    ? (s.isHi
                                          ? 'अभी कोई ग्राहक नहीं है'
                                          : 'No customers yet')
                                    : (s.isHi
                                          ? 'अभी कोई सप्लायर नहीं है'
                                          : 'No suppliers yet'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                s.isHi
                                    ? 'उधार और पेमेंट ट्रैक करने के लिए संपर्क जोड़ें।'
                                    : 'Add contacts to track credit and history.',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 2, 16, 96),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final p = filtered[idx];
                          final hasDue = p.balance > 0;
                          final isCredit = p.balance < 0;
                          return Card(
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () =>
                                  context.push('/party-form', extra: p),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 42,
                                      height: 42,
                                      decoration: BoxDecoration(
                                        color: KhataColors.softIndigo(isDark),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Center(
                                        child: Text(
                                          p.name.isNotEmpty
                                              ? p.name[0].toUpperCase()
                                              : 'P',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800,
                                            color: isDark
                                                ? KhataColors.navIndigoLight
                                                : KhataColors.brandIndigo,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            p.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 15,
                                            ),
                                          ),
                                          Text(
                                            '${p.phone.isEmpty ? 'No phone' : p.phone}${p.gstin.isNotEmpty ? ' • ${p.gstin}' : ''}',
                                            style: const TextStyle(
                                              fontSize: 12,
                                              color: KhataColors.mutedSlate,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          '$symbol${p.balance.abs().toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                            color: hasDue
                                                ? (_kind == 'customer'
                                                      ? KhataColors.emerald
                                                      : KhataColors.accentCoral)
                                                : (isCredit
                                                      ? KhataColors.brandIndigo
                                                      : KhataColors.mutedSlate),
                                          ),
                                        ),
                                        Text(
                                          hasDue
                                              ? (_kind == 'customer'
                                                    ? (s.isHi
                                                          ? 'लेना है'
                                                          : 'To Receive')
                                                    : (s.isHi
                                                          ? 'देना है'
                                                          : 'To Pay'))
                                              : (s.isHi ? 'क्लियर' : 'Settled'),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: KhataColors.mutedSlate,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (hasDue) ...[
                                      const SizedBox(width: 10),
                                      FilledButton.tonal(
                                        style: FilledButton.styleFrom(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 6,
                                          ),
                                          shape: const StadiumBorder(),
                                          backgroundColor:
                                              KhataColors.softIndigo(isDark),
                                        ),
                                        onPressed: () => _showSettleDialog(
                                          context,
                                          symbol,
                                          p,
                                          s.isHi,
                                        ),
                                        child: Text(
                                          s.isHi ? 'हिसाब' : 'Settle it',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            color: isDark
                                                ? KhataColors.navIndigoLight
                                                : KhataColors.brandIndigo,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showSettleDialog(
    BuildContext context,
    String symbol,
    PartyAccount party,
    bool isHi,
  ) async {
    final amtCtrl = TextEditingController(
      text: party.balance.toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isHi ? '${party.name} का हिसाब' : 'Settle ${party.name}'),
        content: TextField(
          controller: amtCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '${isHi ? 'राशि' : 'Amount received'} ($symbol)',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KhataColors.brandIndigo,
            ),
            onPressed: () async {
              final amt = double.tryParse(amtCtrl.text) ?? 0;
              if (amt > 0) {
                await ref
                    .read(partiesProvider.notifier)
                    .settleBalance(party.id, amt);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isHi ? 'पेमेंट सेव करें' : 'Save payment'),
          ),
        ],
      ),
    );
  }
}

class _PartySegPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _PartySegPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? KhataColors.brandIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : (isDark ? KhataColors.navInactive : KhataColors.mutedSlate),
          ),
        ),
      ),
    );
  }
}
