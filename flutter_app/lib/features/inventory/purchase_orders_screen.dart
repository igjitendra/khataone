import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Purchase Orders & Receive Stock Screen (updates inventory & supplier payable balance).
class PurchaseOrdersScreen extends ConsumerWidget {
  const PurchaseOrdersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final posAsync = ref.watch(purchaseOrdersProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi
              ? 'खरीद ऑर्डर (Purchase Orders)'
              : 'Purchase Orders & Stock In',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreatePoSheet(context, ref),
        icon: const Icon(Icons.add_shopping_cart),
        label: Text(s.isHi ? 'नया PO / स्टॉक लें' : 'New PO / Receive Stock'),
      ),
      body: posAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) {
          if (list.isEmpty) {
            return Center(
              child: Text(
                s.isHi ? 'अभी कोई Purchase Order नहीं है।' : 'No purchase orders yet. Tap + to order or receive stock.',
                style: const TextStyle(color: KhataColors.mutedSlate),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
            itemCount: list.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (_, idx) {
              final po = list[idx];
              final isReceived = po.status == 'received';
              final dt = DateFormat('dd MMM yyyy')
                  .format(DateTime.fromMillisecondsSinceEpoch(po.createdAt));

              return Card(
                child: ListTile(
                  title: Row(
                    children: [
                      Text(
                        po.poNumber,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color:
                              (isReceived
                                      ? KhataColors.emerald
                                      : KhataColors.amber)
                                  .withOpacity(0.14),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          po.status.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isReceived
                                ? KhataColors.emerald
                                : KhataColors.amber,
                          ),
                        ),
                      ),
                    ],
                  ),
                  subtitle: Text(
                    '${po.supplierName} • ${po.items.length} items • $dt',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$symbol${po.totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      if (!isReceived) ...[
                        const SizedBox(width: 8),
                        FilledButton.tonal(
                          onPressed: () =>
                              _confirmReceivePo(context, ref, symbol, po),
                          child: Text(s.isHi ? 'रिसीव करें' : 'Receive'),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _confirmReceivePo(
    BuildContext context,
    WidgetRef ref,
    String symbol,
    PurchaseOrderRecord po,
  ) async {
    final paidCtrl = TextEditingController(
      text: po.totalAmount.toStringAsFixed(2),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Receive ${po.poNumber}'),
        content: TextField(
          controller: paidCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Paid Now ($symbol)',
            helperText: 'Remaining amount is added to supplier payable.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final paid = double.tryParse(paidCtrl.text) ?? 0;
              await ref
                  .read(purchaseOrdersProvider.notifier)
                  .receivePo(po.id, paid);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Confirm Stock In'),
          ),
        ],
      ),
    );
  }

  Future<void> _showCreatePoSheet(BuildContext context, WidgetRef ref) async {
    final parties = ref.read(partiesProvider).valueOrNull ?? [];
    final suppliers = parties.where((p) => p.kind == 'supplier').toList();
    final products = ref.read(productsProvider).valueOrNull ?? [];
    if (products.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Add products first!')));
      return;
    }

    PartyAccount? selectedSupplier = suppliers.isNotEmpty
        ? suppliers.first
        : null;
    ProductItem selectedProd = products.first;
    final qtyCtrl = TextEditingController(text: '10');
    final costCtrl = TextEditingController(text: '${selectedProd.costPrice}');
    bool receiveNow = true;
    final items = <PurchaseOrderItem>[];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          final total = items.fold(0.0, (a, b) => a + b.lineTotal);
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Create Purchase Order / Receive Stock',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: selectedSupplier?.id,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Direct / Cash Purchase'),
                    ),
                    for (final sup in suppliers)
                      DropdownMenuItem(value: sup.id, child: Text(sup.name)),
                  ],
                  onChanged: (id) {
                    setState(() {
                      selectedSupplier = id == null
                          ? null
                          : suppliers.firstWhere((e) => e.id == id);
                    });
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        value: selectedProd.id,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Product'),
                        items: [
                          for (final p in products)
                            DropdownMenuItem(
                              value: p.id,
                              child: Text(
                                p.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) {
                          setState(() {
                            selectedProd = products.firstWhere(
                              (e) => e.id == id,
                            );
                            costCtrl.text = '${selectedProd.costPrice}';
                          });
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Qty'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: costCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Cost'),
                      ),
                    ),
                    IconButton.filled(
                      onPressed: () {
                        final q = double.tryParse(qtyCtrl.text) ?? 0;
                        final c = double.tryParse(costCtrl.text) ?? 0;
                        if (q <= 0) return;
                        setState(() {
                          items.add(
                            PurchaseOrderItem(
                              productId: selectedProd.id,
                              name: selectedProd.name,
                              unit: selectedProd.unit,
                              qty: q,
                              costPrice: c,
                            ),
                          );
                        });
                      },
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (items.isNotEmpty)
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 160),
                    child: ListView(
                      shrinkWrap: true,
                      children: [
                        for (int i = 0; i < items.length; i++)
                          ListTile(
                            dense: true,
                            title: Text(
                              '${items[i].name} (${items[i].qty} ${items[i].unit} x ${items[i].costPrice})',
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () =>
                                  setState(() => items.removeAt(i)),
                            ),
                          ),
                      ],
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Receive into stock immediately'),
                  value: receiveNow,
                  onChanged: (v) => setState(() => receiveNow = v),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: items.isEmpty
                      ? null
                      : () async {
                          await ref
                              .read(purchaseOrdersProvider.notifier)
                              .createPo(
                                supplierId: selectedSupplier?.id,
                                supplierName:
                                    selectedSupplier?.name ?? 'Direct Supplier',
                                items: items,
                                receiveImmediately: receiveNow,
                                paidAmount: total,
                              );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                  child: Text('Save PO (Total: ${total.toStringAsFixed(2)})'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
