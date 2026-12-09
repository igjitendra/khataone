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
        final categories = <String>{
          'All',
          ...allProducts.map((p) => p.category),
        };
        final q = _searchCtrl.text.trim().toLowerCase();

        final filtered = allProducts.where((p) {
          if (_selectedCategory != 'All' && p.category != _selectedCategory)
            return false;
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
                        final match = allProducts
                            .where((p) => p.barcode == code || p.sku == code)
                            .toList();
                        if (match.isNotEmpty) {
                          ref
                              .read(cartProvider.notifier)
                              .addProduct(match.first);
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
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () async {
                      final scanned = await context.push<String>(
                        '/scanner?pick=1',
                      );
                      if (scanned != null &&
                          scanned.isNotEmpty &&
                          context.mounted) {
                        final match = allProducts
                            .where(
                              (p) => p.barcode == scanned || p.sku == scanned,
                            )
                            .toList();
                        if (match.isNotEmpty) {
                          ref
                              .read(cartProvider.notifier)
                              .addProduct(match.first);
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
                        onSelected: (_) =>
                            setState(() => _selectedCategory = cat),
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
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 48,
                            color: KhataColors.mutedSlate,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            allProducts.isEmpty
                                ? (s.isHi
                                      ? 'अभी कोई प्रोडक्ट नहीं है'
                                      : 'No products in your shop yet')
                                : (s.isHi
                                      ? 'कोई प्रोडक्ट नहीं मिला'
                                      : 'No matching products'),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            alignment: WrapAlignment.center,
                            children: [
                              FilledButton.icon(
                                onPressed: () => context.push('/ready-list'),
                                icon: const Icon(
                                  Icons.playlist_add_check_rounded,
                                ),
                                label: Text(
                                  s.isHi
                                      ? 'तैयार लिस्ट से जोड़ें'
                                      : 'Pick from Ready List',
                                ),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => context.push('/product-form'),
                                icon: const Icon(Icons.add),
                                label: Text(s.addProduct),
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  : LayoutBuilder(
                      builder: (ctx, constraints) {
                        final cols = (constraints.maxWidth / 175).floor().clamp(
                          2,
                          5,
                        );
                        return GridView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 96),
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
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
                              onTap: () => _handlePosItemTap(item, symbol),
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
              const SizedBox(
                width: 390,
                child: CartCheckoutPanel(isEmbedded: true),
              ),
            ],
          );
        }

        return Stack(
          children: [
            posBody,
            if (cart.lines.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: SafeArea(
                  top: false,
                  child: Material(
                    elevation: 8,
                    shadowColor: KhataColors.brandIndigo.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(28),
                    clipBehavior: Clip.antiAlias,
                    child: Ink(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            KhataColors.navIndigo,
                            KhataColors.brandIndigo,
                          ],
                        ),
                      ),
                      child: InkWell(
                        onTap: () => context.push('/cart'),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                          child: Row(
                            children: [
                              Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.22),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.shopping_bag_outlined,
                                  color: Colors.white,
                                  size: 19,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '${s.isHi ? 'कार्ट देखें' : 'View cart'} • ${cart.totalQty.toStringAsFixed(cart.totalQty % 1 == 0 ? 0 : 1)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '$symbol${totals.grandTotal.toStringAsFixed(2)}',
                                      style: const TextStyle(
                                        color: KhataColors.brandIndigo,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14,
                                      ),
                                    ),
                                    const SizedBox(width: 4),
                                    const Icon(
                                      Icons.arrow_forward_rounded,
                                      size: 16,
                                      color: KhataColors.brandIndigo,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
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

  Future<void> _handlePosItemTap(ProductItem item, String symbol) async {
    if (item.sellPrice > 0) {
      ref.read(cartProvider.notifier).addProduct(item);
      return;
    }
    final s = ref.read(stringsProvider);
    final ctrl = TextEditingController();
    bool saveToCatalog = true;
    final price = await showDialog<double>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText:
                      '${s.isHi ? 'बिक्री मूल्य दर्ज करें' : 'Enter Selling Price'} ($symbol)',
                ),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: saveToCatalog,
                onChanged: (v) => setState(() => saveToCatalog = v ?? true),
                title: Text(
                  s.isHi
                      ? 'दुकान के रेट में सेव करें'
                      : 'Save price to product catalog',
                  style: const TextStyle(fontSize: 13),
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
              onPressed: () {
                final v = double.tryParse(ctrl.text.trim()) ?? 0.0;
                Navigator.pop(ctx, v);
              },
              child: Text(s.isHi ? 'कार्ट में डालें' : 'Add to Bill'),
            ),
          ],
        ),
      ),
    );
    if (price == null || price <= 0) return;
    final updated = item.copyWith(
      sellPrice: price,
      mrp: item.mrp > 0 ? item.mrp : price,
    );
    if (saveToCatalog) {
      await ref.read(productsProvider.notifier).saveProduct(updated);
    }
    ref.read(cartProvider.notifier).addProduct(updated);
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: stockColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${item.stockQty.toStringAsFixed(item.stockQty % 1 == 0 ? 0 : 1)} ${item.unit}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: stockColor,
                      ),
                    ),
                  ),
                  if (inCartQty > 0)
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: KhataColors.accentCoral,
                      child: Text(
                        inCartQty.toStringAsFixed(0),
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const Spacer(),
              Text(
                item.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Text(
                    item.sellPrice > 0
                        ? '$symbol${item.sellPrice.toStringAsFixed(2)}'
                        : 'Set $symbol',
                    style: TextStyle(
                      fontSize: item.sellPrice > 0 ? 16 : 13,
                      fontWeight: FontWeight.w800,
                      color: item.sellPrice > 0
                          ? KhataColors.brandIndigo
                          : KhataColors.accentCoral,
                    ),
                  ),
                  const Spacer(),
                  if (item.taxRate > 0)
                    Text(
                      '${item.taxRate.toStringAsFixed(0)}% GST',
                      style: const TextStyle(
                        fontSize: 10,
                        color: KhataColors.mutedSlate,
                      ),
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
