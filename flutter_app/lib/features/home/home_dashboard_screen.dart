import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../products/sold_by_sheet.dart';

/// Khazana-style Home Dashboard (Screenshot 1):
/// Today's hero summary (with Avg sale, Profit, Items, Orders),
/// 4x2 Quick actions, Invoices card, You'll get / You'll give cards,
/// Status banner, Recently Sold, and Recent Sales.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  String _relativeTime(int createdAtMs, bool isHi) {
    final diff = DateTime.now().difference(
      DateTime.fromMillisecondsSinceEpoch(createdAtMs),
    );
    if (diff.inMinutes < 1) return isHi ? 'अभी' : 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('dd MMM')
        .format(DateTime.fromMillisecondsSinceEpoch(createdAtMs));
  }

  String _paymentLabel(InvoiceRecord inv, bool isHi) {
    if (inv.dueAmount > 0 && inv.paidAmount <= 0) {
      return isHi ? 'उधार (Pay Later)' : 'Pay Later';
    }
    switch (inv.paymentModes.toLowerCase()) {
      case 'upi':
        return 'QR Pay';
      case 'card':
        return isHi ? 'कार्ड' : 'Card';
      case 'due':
        return isHi ? 'उधार' : 'Pay Later';
      default:
        return isHi ? 'नकद' : 'Cash';
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final now = DateTime.now();
    final todayStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).millisecondsSinceEpoch;
    final todayInvoices = invoices
        .where((i) => i.docType == 'invoice' && i.createdAt >= todayStart)
        .toList();
    final todaySales = todayInvoices.fold<double>(
      0.0,
      (sum, i) => sum + i.grandTotal,
    );
    final avgSale = todayInvoices.isEmpty
        ? 0.0
        : (todaySales / todayInvoices.length);
    final todayItems = todayInvoices.fold<double>(
      0.0,
      (sum, i) => sum + i.items.fold<double>(0.0, (a, b) => a + b.qty),
    );
    final costByName = {for (final p in products) p.name: p.costPrice};
    final todayProfit = todayInvoices.fold<double>(0.0, (sum, inv) {
      return sum +
          inv.items.fold<double>(0.0, (lineSum, li) {
            final cost = costByName[li.name] ?? (li.unitPrice * 0.85);
            return lineSum + ((li.unitPrice - cost) * li.qty);
          });
    });

    final customersOwing = parties
        .where((p) => p.kind == 'customer' && p.balance > 0)
        .toList();
    final suppliersOwed = parties
        .where((p) => p.kind == 'supplier' && p.balance > 0)
        .toList();
    final youWillGet = customersOwing.fold<double>(
      0.0,
      (a, b) => a + b.balance,
    );
    final youWillGive = suppliersOwed.fold<double>(
      0.0,
      (a, b) => a + b.balance,
    );
    final totalInvoiceDue = invoices
        .where((i) => i.docType == 'invoice' && i.dueAmount > 0)
        .fold<double>(0.0, (a, b) => a + b.dueAmount);
    final toReceive = youWillGet > 0 ? youWillGet : totalInvoiceDue;

    final lowOrOutCount = products
        .where((p) => p.isLowStock || p.isOutOfStock)
        .length;

    // Build unique "Recently Sold" products from recent invoices
    final prodByName = {
      for (final p in products) p.name.trim().toLowerCase(): p,
    };
    final recentlySold = <ProductItem>[];
    final seenNames = <String>{};
    for (final inv in invoices) {
      for (final li in inv.items) {
        final key = li.name.trim().toLowerCase();
        if (seenNames.contains(key)) continue;
        seenNames.add(key);
        final matched = prodByName[key];
        recentlySold.add(
          matched ??
              ProductItem(
                id: '',
                businessId: biz?.id ?? '',
                name: li.name,
                unit: li.unit,
                sellPrice: li.unitPrice,
                category: 'Product',
              ),
        );
        if (recentlySold.length >= 3) break;
      }
      if (recentlySold.length >= 3) break;
    }

    final recentInvoices = invoices.take(5).toList();
    final actionSurface = isDark ? KhataColors.darkCard : Colors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        // 1. Today Hero Card (Screenshot 1)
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
          child: Stack(
            children: [
              Positioned(
                right: -6,
                top: -4,
                child: Icon(
                  Icons.storefront_rounded,
                  size: 112,
                  color: Colors.white.withOpacity(0.10),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isHi ? 'आज (Today)' : 'Today',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    DateFormat('EEE, MMM d, yyyy').format(now),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      s.isHi ? 'कुल बिक्री' : 'Total sales',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '$symbol${todaySales.toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 30,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    todayInvoices.isEmpty
                        ? (s.isHi
                              ? 'आज अभी कोई बिक्री नहीं हुई'
                              : 'No sales yet today')
                        : (s.isHi
                              ? 'औसत बिक्री $symbol${avgSale.toStringAsFixed(2)}'
                              : 'Avg sale $symbol${avgSale.toStringAsFixed(2)}'),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.80),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _HeroStatTile(
                        icon: Icons.account_balance_wallet_outlined,
                        label: s.isHi ? 'मुनाफ़ा' : 'Profit',
                        value: '$symbol${todayProfit.toStringAsFixed(2)}',
                      ),
                      const SizedBox(width: 8),
                      _HeroStatTile(
                        icon: Icons.shopping_cart_outlined,
                        label: s.isHi ? 'आइटम' : 'Items',
                        value: todayItems.toStringAsFixed(
                          todayItems % 1 == 0 ? 0 : 1,
                        ),
                      ),
                      const SizedBox(width: 8),
                      _HeroStatTile(
                        icon: Icons.shopping_bag_outlined,
                        label: s.isHi ? 'ऑर्डर' : 'Orders',
                        value: '${todayInvoices.length}',
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. Quick Actions (4x2 Grid matching Screenshot 1)
        Text(
          s.isHi ? 'तुरंत काम (Quick actions)' : 'Quick actions',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 10,
          childAspectRatio: 0.88,
          children: [
            _QuickActionTile(
              icon: Icons.qr_code_scanner_rounded,
              label: s.isHi ? 'स्कैन' : 'Scan',
              bg: actionSurface,
              onTap: () => context.push('/scanner'),
            ),
            _QuickActionTile(
              icon: Icons.inventory_2_outlined,
              label: s.isHi ? 'प्रोडक्ट जोड़ें' : 'Add Product',
              bg: actionSurface,
              onTap: () => showQuickAddProductSheet(context, ref),
            ),
            _QuickActionTile(
              icon: Icons.shopping_cart_outlined,
              label: s.isHi ? 'तेज़ बिल' : 'Quick Sale',
              bg: actionSurface,
              onTap: () => context.push('/pos'),
            ),
            _QuickActionTile(
              icon: Icons.receipt_long_outlined,
              label: s.isHi ? 'खरीद बिल' : 'Scan bill',
              bg: actionSurface,
              onTap: () => context.push('/purchase-orders'),
            ),
            _QuickActionTile(
              icon: Icons.payments_outlined,
              label: s.paymentIn,
              bg: actionSurface,
              onTap: () => context.push('/khata'),
            ),
            _QuickActionTile(
              icon: Icons.post_add_outlined,
              label: s.isHi ? 'खर्च लिखें' : 'Add expense',
              bg: actionSurface,
              onTap: () => context.push('/books'),
            ),
            _QuickActionTile(
              icon: Icons.menu_book_outlined,
              label: s.isHi ? 'रोज़नामचा' : 'Day Book',
              bg: actionSurface,
              onTap: () => context.push('/books'),
            ),
            _QuickActionTile(
              icon: Icons.warehouse_outlined,
              label: s.isHi ? 'इन्वेंटरी' : 'Inventory',
              bg: actionSurface,
              onTap: () => context.push('/stocktake'),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // 3. Invoices Summary Card (Screenshot 1)
        Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/documents'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: KhataColors.softIndigo(isDark),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.description_outlined,
                      size: 20,
                      color: isDark
                          ? KhataColors.navIndigoLight
                          : KhataColors.brandIndigo,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.isHi ? 'इनवॉइस (Invoices)' : 'Invoices',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          toReceive > 0
                              ? (s.isHi
                                    ? '$symbol${toReceive.toStringAsFixed(0)} लेना बाकी'
                                    : '$symbol${toReceive.toStringAsFixed(0)} to receive')
                              : (s.isHi
                                    ? 'अपना पहला बिल बनाएँ'
                                    : 'Make your first invoice'),
                          style: TextStyle(
                            fontSize: 12.5,
                            color: isDark
                                ? KhataColors.navInactive
                                : KhataColors.mutedSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Material(
                    color: KhataColors.brandIndigo,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => context.push('/pos'),
                      child: const SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(Icons.add, size: 19, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // 4. You'll get / You'll give Cards (Screenshot 1)
        Row(
          children: [
            Expanded(
              child: _DueSummaryCard(
                icon: Icons.south_west_rounded,
                iconBg: KhataColors.softEmerald(isDark),
                iconColor: KhataColors.emerald,
                title: s.isHi ? 'लेना है (You\'ll get)' : "You'll get",
                amount: '$symbol${youWillGet.toStringAsFixed(0)}',
                amountColor: youWillGet > 0 ? KhataColors.emerald : null,
                subtitle: customersOwing.isEmpty
                    ? '—'
                    : (s.isHi
                          ? '${customersOwing.length} ग्राहक से'
                          : 'from ${customersOwing.length} ${customersOwing.length == 1 ? 'customer' : 'customers'}'),
                onTap: () => context.push('/khata'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _DueSummaryCard(
                icon: Icons.north_east_rounded,
                iconBg: KhataColors.softCoral(isDark),
                iconColor: KhataColors.accentCoral,
                title: s.isHi ? 'देना है (You\'ll give)' : "You'll give",
                amount: '$symbol${youWillGive.toStringAsFixed(0)}',
                amountColor: youWillGive > 0 ? KhataColors.accentCoral : null,
                subtitle: suppliersOwed.isEmpty
                    ? '—'
                    : (s.isHi
                          ? '${suppliersOwed.length} सप्लायर को'
                          : 'to ${suppliersOwed.length} ${suppliersOwed.length == 1 ? 'supplier' : 'suppliers'}'),
                onTap: () => context.push('/khata'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // 5. Status Banner ("You're all caught up" / Stock Health - Screenshot 1)
        Material(
          color: lowOrOutCount == 0
              ? KhataColors.softEmerald(isDark)
              : KhataColors.softCoral(isDark),
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/stocktake'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color:
                          (lowOrOutCount == 0
                                  ? KhataColors.emerald
                                  : KhataColors.amber)
                              .withOpacity(0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      lowOrOutCount == 0
                          ? Icons.check_circle_outline_rounded
                          : Icons.warning_amber_rounded,
                      size: 19,
                      color: lowOrOutCount == 0
                          ? KhataColors.emerald
                          : KhataColors.amber,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          lowOrOutCount == 0
                              ? (s.isHi
                                    ? 'सब कुछ ठीक है'
                                    : "You're all caught up")
                              : (s.isHi
                                    ? '$lowOrOutCount आइटम में स्टॉक कम/खत्म'
                                    : '$lowOrOutCount items low or out of stock'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                        Text(
                          lowOrOutCount == 0
                              ? (s.isHi
                                    ? 'स्टॉक सही है और कोई बकाया अलर्ट नहीं है'
                                    : 'Stock is healthy and no dues are pending')
                              : (s.isHi
                                    ? 'स्टॉक अपडेट करने के लिए टैप करें'
                                    : 'Tap to review stocktake & restock list'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? KhataColors.navInactive
                                : KhataColors.mutedSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: KhataColors.mutedSlate,
                  ),
                ],
              ),
            ),
          ),
        ),

        // Quick Start Ready-List Card if catalog is empty
        if (products.isEmpty) ...[
          const SizedBox(height: 14),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => context.push('/ready-list'),
              leading: CircleAvatar(
                backgroundColor: KhataColors.softIndigo(isDark),
                child: const Icon(
                  Icons.playlist_add_check_rounded,
                  color: KhataColors.brandIndigo,
                ),
              ),
              title: Text(
                s.isHi ? 'तैयार लिस्ट से प्रोडक्ट चुनें' : 'Pick your products',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                s.isHi
                    ? '23 बिज़नेस के 1,250+ आइटम 1-टैप में जोड़ें'
                    : 'Add many items at once from a ready list for your shop',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
            ),
          ),
        ],

        // 6. Recently Sold (Screenshot 1)
        if (recentlySold.isNotEmpty) ...[
          const SizedBox(height: 18),
          Text(
            s.isHi ? 'हाल ही में बिके (Recently Sold)' : 'Recently Sold',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final item in recentlySold) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: KhataColors.softIndigo(isDark),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Center(
                        child: Text(
                          item.name.isNotEmpty
                              ? item.name[0].toUpperCase()
                              : 'P',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? KhataColors.navIndigoLight
                                : KhataColors.brandIndigo,
                          ),
                        ),
                      ),
                    ),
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
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            item.category == 'General'
                                ? 'Product'
                                : item.category,
                            style: const TextStyle(
                              fontSize: 12,
                              color: KhataColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '$symbol${item.sellPrice.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Material(
                      color: KhataColors.accentCoral,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          ref.read(cartProvider.notifier).addProduct(item);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                s.isHi
                                    ? 'कार्ट में जोड़ा गया: ${item.name}'
                                    : 'Added to cart: ${item.name}',
                              ),
                              duration: const Duration(milliseconds: 900),
                            ),
                          );
                        },
                        child: const SizedBox(
                          width: 32,
                          height: 32,
                          child: Icon(Icons.add, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
        ],

        // 7. Recent Sales + View all (Screenshot 1)
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                s.isHi ? 'हालिया बिक्री (Recent Sales)' : 'Recent Sales',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            TextButton(
              onPressed: () => context.go('/sales'),
              child: Text(
                s.isHi ? 'सभी देखें' : 'View all',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (recentInvoices.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
              child: Center(
                child: Text(
                  s.isHi
                      ? 'अभी कोई बिल नहीं है — Quick Sale दबाएँ'
                      : 'No sales yet — tap Quick Sale to start billing',
                  style: const TextStyle(color: KhataColors.mutedSlate),
                ),
              ),
            ),
          )
        else
          for (final inv in recentInvoices) ...[
            Card(
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => context.push('/invoice-detail', extra: inv),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: KhataColors.softIndigo(isDark),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.schedule_rounded,
                          size: 20,
                          color: isDark
                              ? KhataColors.navIndigoLight
                              : KhataColors.brandIndigo,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              inv.billNo,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                              ),
                            ),
                            Text(
                              '${inv.items.fold<double>(0, (a, b) => a + b.qty).toStringAsFixed(0)} items • ${_relativeTime(inv.createdAt, s.isHi)}',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                          Text(
                            _paymentLabel(inv, s.isHi),
                            style: const TextStyle(
                              fontSize: 12,
                              color: KhataColors.mutedSlate,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
      ],
    );
  }
}

class _HeroStatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _HeroStatTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.11),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.16),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, size: 15, color: Colors.white),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
                      fontSize: 10,
                    ),
                  ),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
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

class _DueSummaryCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg;
  final Color iconColor;
  final String title;
  final String amount;
  final Color? amountColor;
  final String subtitle;
  final VoidCallback onTap;

  const _DueSummaryCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.amount,
    this.amountColor,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: iconBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 16, color: iconColor),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                amount,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: amountColor,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: KhataColors.mutedSlate,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.label,
    required this.bg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Theme.of(context).dividerColor.withOpacity(0.15),
              ),
            ),
            child: Icon(icon, color: KhataColors.brandIndigo, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
