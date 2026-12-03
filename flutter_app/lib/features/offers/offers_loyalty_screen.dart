import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline Offers, Discounts & Customer Loyalty Points Screen.
class OffersLoyaltyScreen extends ConsumerWidget {
  const OffersLoyaltyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final offersAsync = ref.watch(offersProvider);
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final loyalCustomers =
        parties
            .where((p) => p.kind == 'customer' && p.loyaltyPoints > 0)
            .toList()
          ..sort((a, b) => b.loyaltyPoints.compareTo(a.loyaltyPoints));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'ऑफ़र व लॉयल्टी पॉइंट्स' : 'Offers & Loyalty Points',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddOfferDialog(context, ref),
        icon: const Icon(Icons.local_offer),
        label: Text(s.isHi ? 'नया ऑफ़र' : 'New Offer'),
      ),
      body: offersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (offers) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          children: [
            Text(
              s.isHi ? 'सक्रिय डिस्काउंट ऑफ़र' : 'Discount Offers',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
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
                      onChanged: (v) =>
                          ref.read(offersProvider.notifier).toggle(o.id, v),
                      title: Text(
                        o.title,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        '${o.discountPct.toStringAsFixed(0)}% OFF'
                        '${o.minBillAmount > 0 ? ' on orders >= $symbol${o.minBillAmount.toStringAsFixed(0)}' : ''}',
                      ),
                      secondary: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () =>
                            ref.read(offersProvider.notifier).remove(o.id),
                      ),
                    ),
                  ),
                ),

            const SizedBox(height: 16),
            Text(
              s.isHi
                  ? 'ग्राहक लॉयल्टी पॉइंट्स (₹100 = 1 पॉइंट)'
                  : 'Customer Loyalty Points (1 pt / ₹100)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (loyalCustomers.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Customers earn loyalty points automatically when billed in POS.',
                  ),
                ),
              )
            else
              for (final c in loyalCustomers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0x1F2FB27C),
                        child: Icon(
                          Icons.stars_rounded,
                          color: KhataColors.emerald,
                        ),
                      ),
                      title: Text(
                        c.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(c.phone.isEmpty ? 'Customer' : c.phone),
                      trailing: Chip(label: Text('${c.loyaltyPoints} pts')),
                    ),
                  ),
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
