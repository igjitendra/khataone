import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline Offers, Discounts & Customer Loyalty Points Screen.
class OffersLoyaltyScreen extends ConsumerWidget {
  final String initialTab; // 'offers' | 'loyalty'
  const OffersLoyaltyScreen({super.key, this.initialTab = 'offers'});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final offersAsync = ref.watch(offersProvider);
    final loyaltyAsync = ref.watch(loyaltyPrefsProvider);
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final allCustomers = parties.where((p) => p.kind == 'customer').toList()
      ..sort((a, b) => b.loyaltyPoints.compareTo(a.loyaltyPoints));

    return DefaultTabController(
      length: 2,
      initialIndex: initialTab == 'loyalty' ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'ऑफ़र व लॉयल्टी पॉइंट्स' : 'Offers & Loyalty Points',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            tabs: [
              Tab(text: s.isHi ? 'डिस्काउंट ऑफ़र' : 'Offers'),
              Tab(text: s.isHi ? 'लॉयल्टी पॉइंट्स' : 'Loyalty points'),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: KhataColors.brandIndigo,
          foregroundColor: Colors.white,
          onPressed: () => _showAddOfferDialog(context, ref),
          icon: const Icon(Icons.local_offer),
          label: Text(s.isHi ? 'नया ऑफ़र' : 'New Offer'),
        ),
        body: TabBarView(
          children: [
            // Tab 1: Offers
            offersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (offers) => ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
                children: [
                  if (offers.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'No offers created yet. Tap + to add a percentage or min-bill offer.',
                        ),
                      ),
                    )
                  else
                    for (final o in offers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: SwitchListTile(
                            value: o.isActive,
                            onChanged: (v) => ref
                                .read(offersProvider.notifier)
                                .toggle(o.id, v),
                            title: Text(
                              o.title,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${o.discountPct.toStringAsFixed(0)}% OFF'
                              '${o.minBillAmount > 0 ? ' on orders >= $symbol${o.minBillAmount.toStringAsFixed(0)}' : ''}',
                            ),
                            secondary: IconButton(
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                await ref
                                    .read(offersProvider.notifier)
                                    .remove(o.id);
                                ref.invalidate(recycleBinProvider);
                              },
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),

            // Tab 2: Loyalty Points Program & Customer Balances
            loyaltyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (loyalty) => ListView(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Loyalty Earn & Redeem Rules',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _editLoyaltyRuleDialog(
                                  context,
                                  ref,
                                  loyalty,
                                ),
                                child: const Text('Edit'),
                              ),
                            ],
                          ),
                          Text(
                            'Earn ${loyalty.pointsPerHundred} pt per ${symbol}100 billed • '
                            '1 pt = $symbol${loyalty.redeemValuePerPoint.toStringAsFixed(2)} • '
                            'Min redeem: ${loyalty.minRedeemPoints} pts',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: KhataColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '${s.isHi ? 'ग्राहक पॉइंट्स' : 'Customer Points'} (${allCustomers.length})',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (allCustomers.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(16),
                        child: Text(
                          'Customers earn loyalty points automatically when billed in POS.',
                        ),
                      ),
                    )
                  else
                    for (final c in allCustomers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Card(
                          child: ListTile(
                            onTap: () =>
                                _adjustCustomerPointsDialog(context, ref, c),
                            leading: const CircleAvatar(
                              backgroundColor: Color(0x1F2FB27C),
                              child: Icon(
                                Icons.stars_rounded,
                                color: KhataColors.emerald,
                              ),
                            ),
                            title: Text(
                              c.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: Text(
                              '${c.phone.isEmpty ? 'Customer' : c.phone} • Tap to add/redeem',
                            ),
                            trailing: Chip(
                              label: Text('${c.loyaltyPoints} pts'),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editLoyaltyRuleDialog(
    BuildContext context,
    WidgetRef ref,
    LoyaltyPrefs cur,
  ) async {
    final earnCtrl = TextEditingController(text: '${cur.pointsPerHundred}');
    final valCtrl = TextEditingController(text: '${cur.redeemValuePerPoint}');
    final minCtrl = TextEditingController(text: '${cur.minRedeemPoints}');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Loyalty Rules'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: earnCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Points earned per 100 spent',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: valCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Discount value per point',
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: minCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Minimum points to redeem',
              ),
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
              await ref
                  .read(loyaltyPrefsProvider.notifier)
                  .save(
                    LoyaltyPrefs(
                      pointsPerHundred: int.tryParse(earnCtrl.text) ?? 1,
                      redeemValuePerPoint: double.tryParse(valCtrl.text) ?? 1.0,
                      minRedeemPoints: int.tryParse(minCtrl.text) ?? 10,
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

  Future<void> _adjustCustomerPointsDialog(
    BuildContext context,
    WidgetRef ref,
    PartyAccount customer,
  ) async {
    final ptsCtrl = TextEditingController(text: '25');
    bool isRedeem = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('${customer.name} (${customer.loyaltyPoints} pts)'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Add Bonus')),
                  ButtonSegment(value: true, label: Text('Redeem')),
                ],
                selected: {isRedeem},
                onSelectionChanged: (v) => setState(() => isRedeem = v.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ptsCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Points'),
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
                final pts = int.tryParse(ptsCtrl.text) ?? 0;
                if (pts <= 0) return;
                await ref
                    .read(khataDbProvider)
                    .awardLoyaltyPoints(customer.id, isRedeem ? -pts : pts);
                ref.invalidate(partiesProvider);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Apply'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddOfferDialog(BuildContext context, WidgetRef ref) async {
    final titleCtrl = TextEditingController();
    final pctCtrl = TextEditingController(text: '10');
    final minCtrl = TextEditingController(text: '0');

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Offline Offer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleCtrl,
              decoration: const InputDecoration(labelText: 'Offer Title *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: pctCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Discount %'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: minCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Minimum Bill Amount (0 = any)',
              ),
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
              if (titleCtrl.text.trim().isEmpty) return;
              final biz = await ref.read(businessProvider.future);
              await ref
                  .read(offersProvider.notifier)
                  .saveOffer(
                    OfferRule(
                      id: '',
                      businessId: biz.id,
                      title: titleCtrl.text.trim(),
                      kind: 'pct_off',
                      discountPct: double.tryParse(pctCtrl.text) ?? 0,
                      minBillAmount: double.tryParse(minCtrl.text) ?? 0,
                      isActive: true,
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
}
