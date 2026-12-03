import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'cart_checkout_sheet.dart';

/// Quick POS Billing Screen — works on touch mobile screens and split-pane desktop screens.
class HomePosScreen extends ConsumerStatefulWidget {
  const HomePosScreen({super.key});

  @override
  ConsumerState<HomePosScreen> createState() => _HomePosScreenState();
}

class _HomePosScreenState extends ConsumerState<HomePosScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';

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
    final productsAsync = ref.watch(productsProvider);
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final isDesktopSplit = MediaQuery.of(context).size.width >= 1024;

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
      data: (allProducts) {
        final categories = <String>{'All', ...allProducts.map((p) => p.category)};
        final q = _searchCtrl.text.trim().toLowerCase();

        final filtered = allProducts.where((p) {
          if (_selectedCategory != 'All' && p.category != _selectedCategory) return false;
          if (q.isEmpty) return true;
          return p.name.toLowerCase().contains(q) ||
              p.sku.toLowerCase().contains(q) ||
              p.barcode.toLowerCase().contains(q);
        }).toList();

        final posBody = Column(
          children: [
            // Search & Scanner Bar
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (val) {
                        // Instant barcode hit via desktop USB HID scanner + Enter
                        final code = val.trim();
                        if (code.isEmpty) return;
                        final match = allProducts.where((p) => p.barcode == code || p.sku == code).toList();
                        if (match.isNotEmpty) {
                          ref.read(cartProvider.notifier).addProduct(match.first);
                          _searchCtrl.clear();
                          setState(() {});
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('Added: ${match.first.name}'),
                              duration: const Duration(milliseconds: 900),
                            ),
                          );
                        }
                      },
                      decoration: InputDecoration(
                        hintText: s.searchProductsHint,
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchCtrl.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  setState(() {});
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final scanned = await context.push<String>('/scanner');
                      if (scanned != null && scanned.isNotEmpty && context.mounted) {
                        final match = allProducts.where((p) => p.barcode == scanned || p.sku == scanned).toList();
                        if (match.isNotEmpty) {
                          ref.read(cartProvider.notifier).addProduct(match.first);
                        } else {
                          _searchCtrl.text = scanned;
                          setState(() {});
                        }
                      }
                    },
                    icon: const Icon(Icons.qr_code_scanner),
                    label: Text(s.isHi ? 'स्कैन' : 'Scan'),
                  ),
                ],
              ),
            ),

            // Category Filter Chips
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final cat in categories)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(cat == 'All' ? s.allCategories : cat),
                        selected: _selectedCategory == cat,
                        onSelected: (_) => setState(() => _selectedCategory = cat),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 6),

            // Product Grid
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.inventory_2_outlined, size: 48, color: KhataColors.mutedSlate),
                          const SizedBox(height: 8),
                          Text(s.isHi ? 'कोई प्रोडक्ट नहीं मिला' : 'No matching products'),
                          const SizedBox(height: 8),
                          OutlinedButton.icon(
                            onPressed: () => context.push('/product-form'),
                            icon: const Icon(Icons.add),
                            label: Text(s.addProduct),
                          ),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (ctx, constraints) {
                        final cols = (constraints.maxWidth / 175).floor().clamp(2, 5);
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: cols,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 1.05,
                          ),
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            final inCartQty = cart.lines
                                .where((l) => l.product.id == item.id)
                                .fold(0.0, (a, b) => a + b.qty);
                            return _ProductPosTile(
                              item: item,
                              symbol: symbol,
                              inCartQty: inCartQty,
                              onTap: () => ref.read(cartProvider.notifier).addProduct(item),
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        );

        if (isDesktopSplit) {
          return Row(
            children: [
              Expanded(flex: 3, child: posBody),
              const VerticalDivider(width: 1),
              const SizedBox(width: 390, child: CartCheckoutPanel(isEmbedded: true)),
            ],
          );
        }

        return Stack(
          children: [
            posBody,
            if (cart.lines.isNotEmpty)
              Positioned(
                left: 14,
                right: 14,
                bottom: 14,
                child: Material(
                  elevation: 6,
                  borderRadius: BorderRadius.circular(16),
                  color: KhataColors.brandNavy,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      builder: (_) => const SizedBox(
                        height: 680,
                        child: CartCheckoutPanel(isEmbedded: false),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.16),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${cart.totalQty.toStringAsFixed(cart.totalQty % 1 == 0 ? 0 : 1)} ${s.isHi ? 'आइटम' : 'items'}',
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              '$symbol${totals.grandTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            s.checkout,
                            style: const TextStyle(
                              color: KhataColors.emeraldBright,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.arrow_forward_rounded, color: KhataColors.emeraldBright),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ProductPosTile extends StatelessWidget {
  final ProductItem item;
  final String symbol;
  final double inCartQty;
  final VoidCallback onTap;

  const _ProductPosTile({
    required this.item,
    required this.symbol,
    required this.inCartQty,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final stockColor = item.isOutOfStock
        ? KhataColors.danger
        : (item.isLowStock ? KhataColors.amber : KhataColors.emerald);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: stockColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.stockQty.toStringAsFixed(item.stockQty % 1 == 0 ? 0 : 1)} ${item.unit}',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: stockColor),
                    ),
                  ),
                  if (inCartQty > 0)
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: KhataColors.accentCoral,
                      child: Text(
                        inCartQty.toStringAsFixed(0),
                        style: const TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    '$symbol${item.sellPrice.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: KhataColors.brandIndigo,
                    ),
                  ),
                  const Spacer(),
                  if (item.taxRate > 0)
                    Text(
                      '${item.taxRate.toStringAsFixed(0)}% GST',
                      style: const TextStyle(fontSize: 10, color: KhataColors.mutedSlate),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
