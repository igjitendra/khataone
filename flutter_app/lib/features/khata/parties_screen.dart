import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class PartiesScreen extends ConsumerStatefulWidget {
  const PartiesScreen({super.key});

  @override
  ConsumerState<PartiesScreen> createState() => _PartiesScreenState();
}

class _PartiesScreenState extends ConsumerState<PartiesScreen> {
  String _kind = 'customer'; // customer | supplier

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final partiesAsync = ref.watch(partiesProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.tabKhata)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPartyDialog(context),
        icon: const Icon(Icons.person_add),
        label: Text(
          _kind == 'customer'
              ? (s.isHi ? 'नया ग्राहक' : 'Add Customer')
              : (s.isHi ? 'नया सप्लायर' : 'Add Supplier'),
        ),
      ),
      body: partiesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (all) {
          final filtered = all.where((p) => p.kind == _kind).toList();
          final totalBal = filtered.fold(0.0, (a, b) => a + b.balance);

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(value: 'customer', label: Text(s.customers)),
                    ButtonSegment(value: 'supplier', label: Text(s.suppliers)),
                  ],
                  selected: {_kind},
                  onSelectionChanged: (val) =>
                      setState(() => _kind = val.first),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: Card(
                  child: ListTile(
                    title: Text(
                      _kind == 'customer' ? s.customers : s.suppliers,
                    ),
                    trailing: Text(
                      '$symbol${totalBal.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: _kind == 'customer'
                            ? KhataColors.emerald
                            : KhataColors.accentCoral,
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          s.isHi
                              ? 'अभी कोई खाता नहीं जुड़ा है।'
                              : 'No parties added yet.',
                          style: const TextStyle(color: KhataColors.mutedSlate),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final p = filtered[idx];
                          return Card(
                            child: ListTile(
                              title: Text(
                                p.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${p.phone.isEmpty ? 'No phone' : p.phone}${p.gstin.isNotEmpty ? ' • GSTIN: ${p.gstin}' : ''}',
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '$symbol${p.balance.toStringAsFixed(2)}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                      color: p.balance > 0
                                          ? KhataColors.accentCoral
                                          : KhataColors.emerald,
                                    ),
                                  ),
                                  if (p.balance > 0) ...[
                                    const SizedBox(width: 8),
                                    FilledButton.tonal(
                                      onPressed: () =>
                                          _showSettleDialog(context, symbol, p),
                                      child: Text(
                                        _kind == 'customer'
                                            ? s.paymentIn
                                            : s.paymentOut,
                                      ),
                                    ),
                                  ],
                                ],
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

  Future<void> _showAddPartyDialog(BuildContext context) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final gstCtrl = TextEditingController();
    final openBalCtrl = TextEditingController(text: '0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(_kind == 'customer' ? 'Add Customer' : 'Add Supplier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Name *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneCtrl,
              decoration: const InputDecoration(labelText: 'Phone'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: gstCtrl,
              decoration: const InputDecoration(labelText: 'GSTIN (Optional)'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: openBalCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Opening Balance'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final biz = await ref.read(businessProvider.future);
              await ref
                  .read(partiesProvider.notifier)
                  .saveParty(
                    PartyAccount(
                      id: '',
                      businessId: biz.id,
                      kind: _kind,
                      name: nameCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                      gstin: gstCtrl.text.trim().toUpperCase(),
                      balance: double.tryParse(openBalCtrl.text) ?? 0,
                    ),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showSettleDialog(
    BuildContext context,
    String symbol,
    PartyAccount party,
  ) async {
    final amtCtrl = TextEditingController(
      text: party.balance.toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Settle ${party.name}'),
        content: TextField(
          controller: amtCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Amount ($symbol)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final amt = double.tryParse(amtCtrl.text) ?? 0;
              if (amt > 0) {
                await ref
                    .read(partiesProvider.notifier)
                    .settleBalance(party.id, amt);
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Record Payment'),
          ),
        ],
      ),
    );
  }
}
