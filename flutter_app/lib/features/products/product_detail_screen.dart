import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'product_icons.dart';

/// Khazana-style Product Details Screen (Screenshot 6):
/// Indigo hero card, 4 quick actions (Print label, Share, Copy Code, Print QR),
/// 2x2 performance metrics, structured Details card, and sticky Add-to-Cart CTA.
class ProductDetailScreen extends ConsumerWidget {
  final ProductItem product;
  const ProductDetailScreen({super.key, required this.product});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final current =
        products.where((p) => p.id == product.id).firstOrNull ?? product;
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    double unitsSold = 0;
    double revenue = 0;
    for (final inv in invoices) {
      if (inv.docType != 'invoice') continue;
      for (final line in inv.items) {
        if (line.productId == current.id ||
            line.name.trim().toLowerCase() ==
                current.name.trim().toLowerCase()) {
          unitsSold += line.qty;
          revenue += line.lineTotal;
        }
      }
    }

    final hasCost = current.costPrice > 0;
    final margin = hasCost ? (current.sellPrice - current.costPrice) : null;
    final stockValue = current.stockQty > 0 && hasCost
        ? current.stockQty * current.costPrice
        : null;
    final code = current.barcode.isNotEmpty ? current.barcode : current.sku;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          current.name,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
        ),
        actions: [
          _CircleHeaderButton(
            isDark: isDark,
            icon: Icons.edit_outlined,
            color: isDark ? Colors.white : const Color(0xFF1A1E2E),
            onTap: () => context.push('/product-form', extra: current),
          ),
          const SizedBox(width: 8),
          _CircleHeaderButton(
            isDark: isDark,
            icon: Icons.delete_outline,
            color: KhataColors.danger,
            onTap: () => _confirmDelete(context, ref, current, s.isHi),
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          // Indigo Hero Summary Card
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        iconForCategory(current.category),
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            current.name,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            current.category,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.78),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _HeroMetric(
                        label: s.isHi ? 'कीमत' : 'Price',
                        value: current.sellPrice > 0
                            ? '$symbol${current.sellPrice.toStringAsFixed(2)}'
                            : '—',
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: s.isHi ? 'स्टॉक' : 'Stock',
                        value: current.stockQty > 0
                            ? '${current.stockQty.toStringAsFixed(current.stockQty % 1 == 0 ? 0 : 1)} ${current.unit}'
                            : '—',
                      ),
                    ),
                    Expanded(
                      child: _HeroMetric(
                        label: s.isHi ? 'खरीद मूल्य' : 'Cost',
                        value: hasCost
                            ? '$symbol${current.costPrice.toStringAsFixed(2)}'
                            : '—',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // 4 Quick Action Buttons
          Row(
            children: [
              _QuickDetailAction(
                icon: Icons.sell_outlined,
                label: s.isHi ? 'प्रिंट लेबल' : 'Print label',
                onTap: () => context.push('/printkit'),
              ),
              const SizedBox(width: 8),
              _QuickDetailAction(
                icon: Icons.share_outlined,
                label: s.isHi ? 'शेयर' : 'Share',
                onTap: () => Share.share(
                  '${current.name} — $symbol${current.sellPrice.toStringAsFixed(2)}'
                  '${code.isNotEmpty ? ' ($code)' : ''}',
                ),
              ),
              const SizedBox(width: 8),
              _QuickDetailAction(
                icon: Icons.copy_outlined,
                label: s.isHi ? 'कोड कॉपी' : 'Copy Code',
                onTap: () async {
                  final copyVal = code.isNotEmpty ? code : current.name;
                  await Clipboard.setData(ClipboardData(text: copyVal));
                  if (context.mounted) {
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(SnackBar(content: Text('Copied: $copyVal')));
                  }
                },
              ),
              const SizedBox(width: 8),
              _QuickDetailAction(
                icon: Icons.qr_code_2_rounded,
                label: s.isHi ? 'QR प्रिंट' : 'Print QR',
                onTap: () => context.push('/printkit'),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 2x2 Metrics Grid
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.trending_up_rounded,
                  value: margin != null
                      ? '$symbol${margin.toStringAsFixed(2)}'
                      : '—',
                  label: s.isHi ? 'मुनाफ़ा / यूनिट' : 'Margin / unit',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Icons.inventory_2_outlined,
                  value: stockValue != null
                      ? '$symbol${stockValue.toStringAsFixed(0)}'
                      : '—',
                  label: s.isHi ? 'स्टॉक वैल्यू' : 'Stock value',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _MetricTile(
                  icon: Icons.shopping_bag_outlined,
                  value: unitsSold.toStringAsFixed(unitsSold % 1 == 0 ? 0 : 1),
                  label: s.isHi ? 'बिकी मात्रा' : 'Units sold',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _MetricTile(
                  icon: Icons.account_balance_wallet_outlined,
                  value: '$symbol${revenue.toStringAsFixed(2)}',
                  label: s.isHi ? 'कुल बिक्री' : 'Revenue',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Details Card
          Text(
            s.isHi ? 'विवरण (Details)' : 'Details',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                _DetailRow(
                  icon: Icons.label_outline,
                  label: s.isHi ? 'कैटेगरी' : 'Category',
                  value: current.category,
                ),
                const Divider(height: 1, indent: 52),
                _DetailRow(
                  icon: Icons.scale_outlined,
                  label: s.isHi ? 'बिक्री यूनिट' : 'Sold by',
                  value: current.unit,
                ),
                const Divider(height: 1, indent: 52),
                _DetailRow(
                  icon: Icons.qr_code_outlined,
                  label: s.isHi ? 'प्रोडक्ट कोड' : 'Product code',
                  value: code.isEmpty ? '—' : code,
                ),
                const Divider(height: 1, indent: 52),
                _DetailRow(
                  icon: Icons.percent_rounded,
                  label: 'GST / Tax',
                  value: current.taxRate > 0
                      ? '${current.taxRate.toStringAsFixed(0)}% (${current.taxInclusive ? 'Incl.' : 'Excl.'})'
                      : '0%',
                ),
                if (current.hsnCode.isNotEmpty) ...[
                  const Divider(height: 1, indent: 52),
                  _DetailRow(
                    icon: Icons.tag_outlined,
                    label: 'HSN / SAC',
                    value: current.hsnCode,
                  ),
                ],
                const Divider(height: 1, indent: 52),
                _DetailRow(
                  icon: Icons.notifications_none_rounded,
                  label: s.isHi ? 'कम स्टॉक अलर्ट' : 'Low-stock alert',
                  value: current.lowStockAlert > 0
                      ? '${current.lowStockAlert.toStringAsFixed(0)} ${current.unit}'
                      : 'Off',
                ),
                if (current.packUnit.isNotEmpty && current.packSize > 1) ...[
                  const Divider(height: 1, indent: 52),
                  _DetailRow(
                    icon: Icons.all_inbox_outlined,
                    label: s.isHi ? 'पैक साइज' : 'Pack size',
                    value:
                        '1 ${current.packUnit} = ${current.packSize.toStringAsFixed(0)} ${current.unit}',
                  ),
                ],
                if (current.trackExpiry && current.expiryDate.isNotEmpty) ...[
                  const Divider(height: 1, indent: 52),
                  _DetailRow(
                    icon: Icons.event_outlined,
                    label: s.isHi ? 'एक्सपायरी' : 'Expiry date',
                    value: current.expiryDate,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 52,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.accentCoral,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              onPressed: () {
                if (current.sellPrice <= 0) {
                  context.push('/product-form', extra: current);
                  return;
                }
                ref.read(cartProvider.notifier).addProduct(current);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      s.isHi
                          ? 'कार्ट में जोड़ा गया: ${current.name}'
                          : 'Added to cart: ${current.name}',
                    ),
                    duration: const Duration(milliseconds: 1100),
                  ),
                );
                Navigator.pop(context);
              },
              icon: const Icon(Icons.add),
              label: Text(
                current.sellPrice > 0
                    ? '${s.isHi ? 'कार्ट में जोड़ें' : 'Add to cart'} • $symbol${current.sellPrice.toStringAsFixed(2)}'
                    : (s.isHi ? 'कीमत सेट करें' : 'Set price to sell'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    ProductItem current,
    bool isHi,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isHi ? 'प्रोडक्ट हटाएँ?' : 'Delete product?'),
        content: Text(current.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isHi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KhataColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(isHi ? 'हटाएँ' : 'Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(productsProvider.notifier).deleteProduct(current.id);
      if (context.mounted) Navigator.pop(context);
    }
  }
}

class _CircleHeaderButton extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _CircleHeaderButton({
    required this.isDark,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? KhataColors.darkCard : Colors.white,
      shape: CircleBorder(
        side: BorderSide(
          color: isDark ? KhataColors.darkBorder : KhataColors.lightBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 38,
          height: 38,
          child: Icon(icon, size: 19, color: color),
        ),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final String label;
  final String value;
  const _HeroMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontSize: 12),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _QuickDetailAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _QuickDetailAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: Column(
        children: [
          Material(
            color: isDark ? KhataColors.darkCard : Colors.white,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 50,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                child: Center(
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
          ),
          const SizedBox(height: 5),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _MetricTile({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: KhataColors.brandIndigo,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: Colors.white, size: 19),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: isDark
                          ? KhataColors.navInactive
                          : KhataColors.mutedSlate,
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
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: KhataColors.softIndigo(isDark),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              icon,
              size: 16,
              color: isDark
                  ? KhataColors.navIndigoLight
                  : KhataColors.brandIndigo,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: isDark
                    ? KhataColors.navInactive
                    : KhataColors.mutedSlate,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
