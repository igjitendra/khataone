import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  String _query = '';
  String _filter = 'all'; // all | low | out

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final productsAsync = ref.watch(productsProvider);

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/product-form'),
        icon: const Icon(Icons.add),
        label: Text(s.addProduct),
      ),
      body: productsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (items) {
          final totalStockValue = items.fold(
            0.0,
            (sum, p) => sum + (p.stockQty.clamp(0, 1e9) * p.costPrice),
          );
          final lowCount = items.where((p) => p.isLowStock).length;
          final outCount = items.where((p) => p.isOutOfStock).length;

          final filtered = items.where((p) {
            if (_filter == 'low' && !p.isLowStock) return false;
            if (_filter == 'out' && !p.isOutOfStock) return false;
            if (_query.isNotEmpty) {
              final q = _query.toLowerCase();
              return p.name.toLowerCase().contains(q) ||
                  p.sku.toLowerCase().contains(q) ||
                  p.barcode.toLowerCase().contains(q);
            }
            return true;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
                child: Row(
                  children: [
                    _StatPill(
                      label: s.isHi ? 'कुल आइटम' : 'Total Items',
                      value: '${items.length}',
                      color: KhataColors.brandNavy,
                    ),
                    const SizedBox(width: 8),
                    _StatPill(
                      label: s.isHi ? 'स्टॉक वैल्यू' : 'Stock Value',
                      value: '$symbol${totalStockValue.toStringAsFixed(0)}',
                      color: KhataColors.emerald,
                    ),
                    const SizedBox(width: 8),
                    _StatPill(
                      label: s.lowStock,
                      value: '$lowCount',
                      color: KhataColors.amber,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (v) => setState(() => _query = v),
                        decoration: InputDecoration(
                          hintText: s.searchProductsHint,
                          prefixIcon: const Icon(Icons.search),
                          isDense: true,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: s.isHi
                          ? 'तैयार लिस्ट से जोड़ें'
                          : 'Pick from Ready List',
                      onPressed: () => context.push('/ready-list'),
                      icon: const Icon(Icons.playlist_add_check_rounded),
                    ),
                    const SizedBox(width: 4),
                    IconButton.filledTonal(
                      tooltip: s.isHi ? 'CSV इम्पोर्ट' : 'CSV Import',
                      onPressed: () => context.push('/csv-import'),
                      icon: const Icon(Icons.upload_file_outlined),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    ChoiceChip(
                      label: Text('${s.allCategories} (${items.length})'),
                      selected: _filter == 'all',
                      onSelected: (_) => setState(() => _filter = 'all'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('${s.lowStock} ($lowCount)'),
                      selected: _filter == 'low',
                      onSelected: (_) => setState(() => _filter = 'low'),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: Text('${s.outOfStock} ($outCount)'),
                      selected: _filter == 'out',
                      onSelected: (_) => setState(() => _filter = 'out'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Expanded(
                child: items.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              CircleAvatar(
                                radius: 34,
                                backgroundColor: KhataColors.brandIndigo
                                    .withOpacity(0.12),
                                child: const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 32,
                                  color: KhataColors.brandIndigo,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                s.isHi
                                    ? 'अपने प्रोडक्ट्स चुनें'
                                    : 'Pick your products',
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                s.isHi
                                    ? 'अपने बिज़नेस की तैयार लिस्ट से एक साथ कई प्रोडक्ट्स जोड़ें।'
                                    : 'Add many items at once from a ready list for your kind of shop.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: KhataColors.brandIndigo,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 22,
                                    vertical: 12,
                                  ),
                                ),
                                onPressed: () => context.push('/ready-list'),
                                icon: const Icon(
                                  Icons.playlist_add_check_rounded,
                                ),
                                label: Text(
                                  s.isHi ? 'तैयार लिस्ट खोलें' : 'Start adding',
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 88),
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) {
                          final item = filtered[idx];
                          return Card(
                            child: ListTile(
                              onTap: () =>
                                  context.push('/product-form', extra: item),
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${item.category} • SKU: ${item.sku.isEmpty ? '-' : item.sku} • Stock: ${item.stockQty.toStringAsFixed(item.stockQty % 1 == 0 ? 0 : 1)} ${item.unit}',
                              ),
                              trailing: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '$symbol${item.sellPrice.toStringAsFixed(2)}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (item.taxRate > 0)
                                    Text(
                                      '${item.taxRate.toStringAsFixed(0)}% GST',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: KhataColors.mutedSlate,
                                      ),
                                    ),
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
}

class _StatPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _StatPill({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
