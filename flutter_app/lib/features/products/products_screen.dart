import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'product_icons.dart';

/// Khazana-style Products Screen (Screenshots 5 & 8):
/// Clean header with Ready List, CSV Import & + buttons, rounded Search/Scan bar,
/// Category dropdown pill & List/Grid switcher, 1-tap coral + / - qty + stepper,
/// Product Action Sheet on tap, and floating indigo View Cart bar.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCat = 'ALL'; // ALL | LOW | OUT | <category name>
  bool _isGrid = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _scanToSearchOrAdd(List<ProductItem> allProducts) async {
    final code = await context.push<String>('/scanner?pick=1');
    if (code == null || code.trim().isEmpty || !mounted) return;
    final trimmed = code.trim();
    final match = allProducts
        .where(
          (p) =>
              p.barcode.toLowerCase() == trimmed.toLowerCase() ||
              p.sku.toLowerCase() == trimmed.toLowerCase(),
        )
        .toList();
    if (match.isNotEmpty) {
      await _addProductToCart(match.first);
    } else {
      _searchCtrl.text = trimmed;
      setState(() {});
    }
  }

  Future<void> _addProductToCart(ProductItem item) async {
    final s = ref.read(stringsProvider);
    final biz = ref.read(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';

    if (item.sellPrice > 0) {
      ref.read(cartProvider.notifier).addProduct(item);
      return;
    }

    // Prompt quick price if item has ₹0 price (Screenshot 3 flow)
    final ctrl = TextEditingController();
    final price = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: s.isHi
                ? 'बिक्री मूल्य ($symbol)'
                : 'Selling price ($symbol)',
            hintText: '0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(s.isHi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.trim()) ?? 0.0;
              Navigator.pop(ctx, v);
            },
            child: Text(s.isHi ? 'जोड़ें' : 'Add'),
          ),
        ],
      ),
    );

    if (price == null || price <= 0) return;
    final updated = item.copyWith(
      sellPrice: price,
      mrp: item.mrp > 0 ? item.mrp : price,
    );
    await ref.read(productsProvider.notifier).saveProduct(updated);
    ref.read(cartProvider.notifier).addProduct(updated);
  }

  Future<void> _showCategoryFilterSheet(
    List<ProductItem> items,
    bool isHi,
  ) async {
    final categories = items.map((e) => e.category).toSet().toList()..sort();
    final lowCount = items.where((p) => p.isLowStock).length;
    final outCount = items.where((p) => p.isOutOfStock).length;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(14),
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            _FilterOptionTile(
              label: isHi ? 'सभी कैटेगरी' : 'All categories',
              count: items.length,
              selected: _selectedCat == 'ALL',
              isDark: isDark,
              onTap: () => Navigator.pop(ctx, 'ALL'),
            ),
            _FilterOptionTile(
              label: isHi ? 'कम स्टॉक' : 'Low stock',
              count: lowCount,
              selected: _selectedCat == 'LOW',
              isDark: isDark,
              onTap: () => Navigator.pop(ctx, 'LOW'),
            ),
            _FilterOptionTile(
              label: isHi ? 'स्टॉक खत्म' : 'Out of stock',
              count: outCount,
              selected: _selectedCat == 'OUT',
              isDark: isDark,
              onTap: () => Navigator.pop(ctx, 'OUT'),
            ),
            if (categories.isNotEmpty) const Divider(),
            for (final c in categories)
              _FilterOptionTile(
                label: c,
                count: items.where((p) => p.category == c).length,
                selected: _selectedCat == c,
                isDark: isDark,
                onTap: () => Navigator.pop(ctx, c),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _selectedCat = picked);
  }

  Future<void> _showProductActionSheet(ProductItem item, String symbol) async {
    final s = ref.read(stringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.35),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                CategoryIconBadge(
                  category: item.category,
                  size: 46,
                  iconSize: 22,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.sellPrice > 0
                            ? '$symbol${item.sellPrice.toStringAsFixed(2)}'
                            : (s.isHi ? 'कीमत सेट नहीं' : 'Price not set'),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: isDark
                              ? KhataColors.navIndigoLight
                              : KhataColors.brandIndigo,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 6),
            _SheetActionRow(
              icon: Icons.shopping_cart_outlined,
              label: s.isHi ? 'कार्ट में जोड़ें' : 'Add to cart',
              color: KhataColors.brandIndigo,
              bg: KhataColors.softIndigo(isDark),
              onTap: () {
                Navigator.pop(ctx);
                _addProductToCart(item);
              },
            ),
            _SheetActionRow(
              icon: Icons.visibility_outlined,
              label: s.isHi ? 'प्रोडक्ट विवरण' : 'Product details',
              color: KhataColors.brandIndigo,
              bg: KhataColors.softIndigo(isDark),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/product-detail', extra: item);
              },
            ),
            _SheetActionRow(
              icon: Icons.print_outlined,
              label: s.isHi ? 'लेबल प्रिंट करें' : 'Print label',
              color: KhataColors.brandIndigo,
              bg: KhataColors.softIndigo(isDark),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/printkit');
              },
            ),
            _SheetActionRow(
              icon: Icons.edit_outlined,
              label: s.isHi ? 'एडिट करें' : 'Edit',
              color: KhataColors.brandIndigo,
              bg: KhataColors.softIndigo(isDark),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/product-form', extra: item);
              },
            ),
            _SheetActionRow(
              icon: Icons.delete_outline,
              label: s.isHi ? 'हटाएँ' : 'Delete',
              color: KhataColors.danger,
              bg: KhataColors.softCoral(isDark),
              onTap: () async {
                Navigator.pop(ctx);
                final ok = await showDialog<bool>(
                  context: context,
                  builder: (dCtx) => AlertDialog(
                    title: Text(s.isHi ? 'प्रोडक्ट हटाएँ?' : 'Delete product?'),
                    content: Text(item.name),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dCtx, false),
                        child: Text(s.isHi ? 'रद्द करें' : 'Cancel'),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.danger,
                        ),
                        onPressed: () => Navigator.pop(dCtx, true),
                        child: Text(s.isHi ? 'हटाएँ' : 'Delete'),
                      ),
                    ],
                  ),
                );
                if (ok == true) {
                  await ref
                      .read(productsProvider.notifier)
                      .deleteProduct(item.id);
                }
              },
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  s.isHi ? 'रद्द करें' : 'Cancel',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final productsAsync = ref.watch(productsProvider);
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return productsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (items) {
        final q = _searchCtrl.text.trim().toLowerCase();
        final unpricedCount = items.where((p) => p.sellPrice <= 0).length;

        final filtered = items.where((p) {
          if (_selectedCat == 'LOW' && !p.isLowStock) return false;
          if (_selectedCat == 'OUT' && !p.isOutOfStock) return false;
          if (_selectedCat != 'ALL' &&
              _selectedCat != 'LOW' &&
              _selectedCat != 'OUT' &&
              p.category != _selectedCat) {
            return false;
          }
          if (q.isNotEmpty) {
            return p.name.toLowerCase().contains(q) ||
                p.sku.toLowerCase().contains(q) ||
                p.barcode.toLowerCase().contains(q) ||
                p.category.toLowerCase().contains(q);
          }
          return true;
        }).toList();

        final filterLabel = switch (_selectedCat) {
          'ALL' => s.isHi ? 'सभी कैटेगरी' : 'All categories',
          'LOW' => s.lowStock,
          'OUT' => s.outOfStock,
          _ => _selectedCat,
        };

        return Stack(
          children: [
            Column(
              children: [
                // Title & Top Action Circles (Screenshot 5 & 8)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: Row(
                    children: [
                      Text(
                        s.tabProducts,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      if (unpricedCount > 0) ...[
                        ActionChip(
                          visualDensity: VisualDensity.compact,
                          backgroundColor: KhataColors.softCoral(isDark),
                          side: BorderSide.none,
                          label: Text(
                            s.isHi
                                ? 'कीमत ($unpricedCount)'
                                : 'Set $unpricedCount ₹',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: KhataColors.accentCoral,
                            ),
                          ),
                          onPressed: () => context.push('/set-prices'),
                        ),
                        const SizedBox(width: 6),
                      ],
                      _HeaderRoundButton(
                        tooltip: s.isHi
                            ? 'तैयार लिस्ट'
                            : 'Pick from Ready List',
                        icon: Icons.checklist_rounded,
                        isDark: isDark,
                        onTap: () => context.push('/ready-list'),
                      ),
                      const SizedBox(width: 8),
                      _HeaderRoundButton(
                        tooltip: s.isHi ? 'CSV इम्पोर्ट' : 'CSV Import',
                        icon: Icons.upload_file_outlined,
                        isDark: isDark,
                        onTap: () => context.push('/csv-import'),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: KhataColors.brandIndigo,
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/product-form'),
                          child: const SizedBox(
                            width: 40,
                            height: 40,
                            child: Icon(
                              Icons.add,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Search Bar with Inline Scan Icon
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    controller: _searchCtrl,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                      hintText: s.isHi
                          ? 'प्रोडक्ट खोजें या स्कैन करें'
                          : 'Search products or scan code',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_searchCtrl.text.isNotEmpty)
                            IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchCtrl.clear();
                                setState(() {});
                              },
                            ),
                          IconButton(
                            tooltip: s.tabScan,
                            icon: Icon(
                              Icons.qr_code_scanner_rounded,
                              size: 20,
                              color: isDark
                                  ? KhataColors.navIndigoLight
                                  : KhataColors.brandIndigo,
                            ),
                            onPressed: () => _scanToSearchOrAdd(items),
                          ),
                        ],
                      ),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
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
                const SizedBox(height: 10),

                // Category Filter Pill + List/Grid Switcher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      Material(
                        color: isDark ? KhataColors.darkCard : Colors.white,
                        shape: StadiumBorder(
                          side: BorderSide(
                            color: isDark
                                ? KhataColors.darkBorder
                                : KhataColors.lightBorder,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _showCategoryFilterSheet(items, s.isHi),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.grid_view_outlined,
                                  size: 16,
                                  color: isDark
                                      ? KhataColors.navIndigoLight
                                      : KhataColors.brandIndigo,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  filterLabel,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 18,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: isDark ? KhataColors.darkCard : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isDark
                                ? KhataColors.darkBorder
                                : KhataColors.lightBorder,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _ViewToggleBtn(
                              icon: Icons.format_list_bulleted_rounded,
                              active: !_isGrid,
                              isDark: isDark,
                              onTap: () => setState(() => _isGrid = false),
                            ),
                            _ViewToggleBtn(
                              icon: Icons.grid_view_rounded,
                              active: _isGrid,
                              isDark: isDark,
                              onTap: () => setState(() => _isGrid = true),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Product List / Grid or Empty State
                Expanded(
                  child: items.isEmpty
                      ? _EmptyProductsView(isHi: s.isHi)
                      : filtered.isEmpty
                      ? Center(
                          child: Text(
                            s.isHi
                                ? 'कोई प्रोडक्ट नहीं मिला'
                                : 'No matching products',
                          ),
                        )
                      : _isGrid
                      ? GridView.builder(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            2,
                            16,
                            cart.lines.isNotEmpty ? 96 : 24,
                          ),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                mainAxisSpacing: 10,
                                crossAxisSpacing: 10,
                                childAspectRatio: 1.05,
                              ),
                          itemCount: filtered.length,
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            final qty = cart.lines
                                .where((l) => l.product.id == item.id)
                                .fold(0.0, (a, b) => a + b.qty);
                            return _ProductGridCard(
                              item: item,
                              symbol: symbol,
                              inCartQty: qty,
                              isDark: isDark,
                              onTap: () =>
                                  _showProductActionSheet(item, symbol),
                              onAdd: () => _addProductToCart(item),
                              onChangeQty: (q) => ref
                                  .read(cartProvider.notifier)
                                  .updateQty(item.id, q),
                            );
                          },
                        )
                      : ListView.separated(
                          padding: EdgeInsets.fromLTRB(
                            16,
                            2,
                            16,
                            cart.lines.isNotEmpty ? 96 : 24,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final item = filtered[idx];
                            final qty = cart.lines
                                .where((l) => l.product.id == item.id)
                                .fold(0.0, (a, b) => a + b.qty);
                            return _ProductRowCard(
                              item: item,
                              symbol: symbol,
                              inCartQty: qty,
                              isDark: isDark,
                              onTap: () =>
                                  _showProductActionSheet(item, symbol),
                              onAdd: () => _addProductToCart(item),
                              onChangeQty: (q) => ref
                                  .read(cartProvider.notifier)
                                  .updateQty(item.id, q),
                            );
                          },
                        ),
                ),
              ],
            ),

            // Floating Indigo View Cart Bar (Screenshot 8)
            if (cart.lines.isNotEmpty)
              Positioned(
                left: 16,
                right: 16,
                bottom: 14,
                child: _ViewCartFloatingBar(
                  symbol: symbol,
                  total: totals.grandTotal,
                  label: s.isHi ? 'कार्ट देखें' : 'View cart',
                  onTap: () => context.push('/cart'),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _HeaderRoundButton extends StatelessWidget {
  final String tooltip;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _HeaderRoundButton({
    required this.tooltip,
    required this.icon,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: KhataColors.softIndigo(isDark),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: isDark
                  ? KhataColors.navIndigoLight
                  : KhataColors.brandIndigo,
            ),
          ),
        ),
      ),
    );
  }
}

class _ViewToggleBtn extends StatelessWidget {
  final IconData icon;
  final bool active;
  final bool isDark;
  final VoidCallback onTap;
  const _ViewToggleBtn({
    required this.icon,
    required this.active,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: active ? KhataColors.softIndigo(isDark) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Icon(
          icon,
          size: 18,
          color: active
              ? (isDark ? KhataColors.navIndigoLight : KhataColors.brandIndigo)
              : KhataColors.mutedSlate,
        ),
      ),
    );
  }
}

class _ProductRowCard extends StatelessWidget {
  final ProductItem item;
  final String symbol;
  final double inCartQty;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final ValueChanged<double> onChangeQty;

  const _ProductRowCard({
    required this.item,
    required this.symbol,
    required this.inCartQty,
    required this.isDark,
    required this.onTap,
    required this.onAdd,
    required this.onChangeQty,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              CategoryIconBadge(category: item.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.isLowStock || item.isOutOfStock
                          ? '${item.category} • ${item.stockQty.toStringAsFixed(0)} ${item.unit}'
                          : item.category,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: item.isOutOfStock
                            ? KhataColors.danger
                            : (item.isLowStock
                                  ? KhataColors.amber
                                  : (isDark
                                        ? KhataColors.navInactive
                                        : KhataColors.mutedSlate)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                item.sellPrice > 0
                    ? '$symbol${item.sellPrice.toStringAsFixed(2)}'
                    : 'Set $symbol',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: item.sellPrice > 0 ? null : KhataColors.accentCoral,
                ),
              ),
              const SizedBox(width: 10),
              if (inCartQty <= 0)
                Material(
                  color: KhataColors.accentCoral,
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onAdd,
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(Icons.add, color: Colors.white, size: 19),
                    ),
                  ),
                )
              else
                Container(
                  height: 34,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: KhataColors.softCoral(isDark),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      InkWell(
                        onTap: () => onChangeQty(inCartQty - 1),
                        borderRadius: BorderRadius.circular(14),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.remove,
                            size: 16,
                            color: KhataColors.accentCoral,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          inCartQty.toStringAsFixed(inCartQty % 1 == 0 ? 0 : 1),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: KhataColors.accentCoral,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => onChangeQty(inCartQty + 1),
                        borderRadius: BorderRadius.circular(14),
                        child: const Padding(
                          padding: EdgeInsets.all(6),
                          child: Icon(
                            Icons.add,
                            size: 16,
                            color: KhataColors.accentCoral,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final ProductItem item;
  final String symbol;
  final double inCartQty;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final ValueChanged<double> onChangeQty;

  const _ProductGridCard({
    required this.item,
    required this.symbol,
    required this.inCartQty,
    required this.isDark,
    required this.onTap,
    required this.onAdd,
    required this.onChangeQty,
  });

  @override
  Widget build(BuildContext context) {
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
                  CategoryIconBadge(
                    category: item.category,
                    size: 38,
                    iconSize: 19,
                  ),
                  if (inCartQty > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: KhataColors.accentCoral,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        inCartQty.toStringAsFixed(0),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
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
              Text(
                item.category,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? KhataColors.navInactive
                      : KhataColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item.sellPrice > 0
                        ? '$symbol${item.sellPrice.toStringAsFixed(0)}'
                        : 'Set $symbol',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                  InkWell(
                    onTap: inCartQty > 0
                        ? () => onChangeQty(inCartQty + 1)
                        : onAdd,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: KhataColors.accentCoral,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.white,
                        size: 18,
                      ),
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

class _ViewCartFloatingBar extends StatelessWidget {
  final String symbol;
  final double total;
  final String label;
  final VoidCallback onTap;

  const _ViewCartFloatingBar({
    required this.symbol,
    required this.total,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 8,
      shadowColor: KhataColors.brandIndigo.withOpacity(0.35),
      borderRadius: BorderRadius.circular(28),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [KhataColors.navIndigo, KhataColors.brandIndigo],
          ),
        ),
        child: InkWell(
          onTap: onTap,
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
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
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
                        '$symbol${total.toStringAsFixed(2)}',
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
    );
  }
}

class _SheetActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color bg;
  final VoidCallback onTap;

  const _SheetActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
      onTap: onTap,
      leading: CircleAvatar(
        radius: 18,
        backgroundColor: bg,
        child: Icon(icon, size: 19, color: color),
      ),
      title: Text(
        label,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: color == KhataColors.danger ? color : null,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: KhataColors.mutedSlate,
      ),
    );
  }
}

class _FilterOptionTile extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _FilterOptionTile({
    required this.label,
    required this.count,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      tileColor: selected ? KhataColors.softIndigo(isDark) : null,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
        ),
      ),
      trailing: Text(
        '$count',
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: selected ? KhataColors.brandIndigo : KhataColors.mutedSlate,
        ),
      ),
      onTap: onTap,
    );
  }
}

class _EmptyProductsView extends StatelessWidget {
  final bool isHi;
  const _EmptyProductsView({required this.isHi});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 36,
              backgroundColor: KhataColors.softIndigo(isDark),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 34,
                color: KhataColors.brandIndigo,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              isHi ? 'अपने प्रोडक्ट्स चुनें' : 'Pick your products',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              isHi
                  ? 'अपने बिज़नेस की तैयार लिस्ट से एक साथ कई प्रोडक्ट्स जोड़ें।'
                  : 'Add many items at once from a ready list for your kind of shop.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isDark
                    ? KhataColors.navInactive
                    : KhataColors.mutedSlate,
              ),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 13,
                ),
              ),
              onPressed: () => context.push('/ready-list'),
              icon: const Icon(Icons.playlist_add_check_rounded),
              label: Text(isHi ? 'तैयार लिस्ट खोलें' : 'Start adding'),
            ),
          ],
        ),
      ),
    );
  }
}
