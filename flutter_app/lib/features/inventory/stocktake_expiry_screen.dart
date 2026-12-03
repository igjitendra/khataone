import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Physical Stocktake (Inventory Audit) & Low-Stock / Expiry Tracker Screen.
class StocktakeExpiryScreen extends ConsumerStatefulWidget {
  const StocktakeExpiryScreen({super.key});

  @override
  ConsumerState<StocktakeExpiryScreen> createState() =>
      _StocktakeExpiryScreenState();
}

class _StocktakeExpiryScreenState extends ConsumerState<StocktakeExpiryScreen> {
  final Map<String, TextEditingController> _countCtrls = {};
  bool _saving = false;

  @override
  void dispose() {
    for (final c in _countCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final productsAsync = ref.watch(productsProvider);

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'स्टॉक मिलान व एक्सपायरी' : 'Stocktake & Expiry',
          ),
          bottom: TabBar(
            tabs: [
              Tab(
                text: s.isHi
                    ? 'फिजिकल गिनती (Stocktake)'
                    : 'Physical Stocktake',
              ),
              Tab(text: s.isHi ? 'एक्सपायरी / कम स्टॉक' : 'Expiry & Low Stock'),
            ],
          ),
        ),
        body: productsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (products) {
            final alertItems = products
                .where(
                  (p) =>
                      p.isLowStock ||
                      p.isOutOfStock ||
                      p.trackExpiry ||
                      p.expiryDate.isNotEmpty,
                )
                .toList();

            return TabBarView(
              children: [
                // Tab 1: Stocktake
                Column(
                  children: [
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final p = products[idx];
                          final ctrl = _countCtrls.putIfAbsent(
                            p.id,
                            () => TextEditingController(
                              text: p.stockQty.toStringAsFixed(
                                p.stockQty % 1 == 0 ? 0 : 1,
                              ),
                            ),
                          );
                          final counted =
                              double.tryParse(ctrl.text) ?? p.stockQty;
                          final diff = counted - p.stockQty;

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          p.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                        Text(
                                          'System: ${p.stockQty} ${p.unit}  •  Diff: ${diff >= 0 ? '+' : ''}${diff.toStringAsFixed(1)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: diff == 0
                                                ? KhataColors.mutedSlate
                                                : (diff > 0
                                                      ? KhataColors.emerald
                                                      : KhataColors.danger),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  SizedBox(
                                    width: 90,
                                    child: TextField(
                                      controller: ctrl,
                                      onChanged: (_) => setState(() {}),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: const InputDecoration(
                                        isDense: true,
                                        labelText: 'Counted',
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: _saving
                              ? null
                              : () async {
                                  setState(() => _saving = true);
                                  final updates = <String, double>{};
                                  for (final p in products) {
                                    final val = double.tryParse(
                                      _countCtrls[p.id]?.text ?? '',
                                    );
                                    if (val != null && val != p.stockQty) {
                                      updates[p.id] = val;
                                    }
                                  }
                                  if (updates.isNotEmpty) {
                                    await ref
                                        .read(khataDbProvider)
                                        .applyStocktake(updates);
                                    ref.invalidate(productsProvider);
                                  }
                                  if (mounted) {
                                    setState(() => _saving = false);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Updated ${updates.length} item(s).',
                                        ),
                                      ),
                                    );
                                  }
                                },
                          icon: const Icon(Icons.check),
                          label: Text(
                            s.isHi
                                ? 'स्टॉक अंतर सेव करें'
                                : 'Apply Stocktake Adjustments',
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // Tab 2: Expiry & Low Stock
                alertItems.isEmpty
                    ? const Center(
                        child: Text(
                          'All stock levels and expiry statuses look healthy.',
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: alertItems.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final p = alertItems[idx];
                          return Card(
                            child: ListTile(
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
                                'Stock: ${p.stockQty} ${p.unit} (Alert <= ${p.lowStockAlert})'
                                '${p.expiryDate.isNotEmpty ? ' • Exp: ${p.expiryDate}' : ''}',
                              ),
                            ),
                          );
                        },
                      ),
              ],
            );
          },
        ),
      ),
    );
  }
}
