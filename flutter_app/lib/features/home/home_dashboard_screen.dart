import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Home Dashboard: Today's hero summary, Make your first bill CTA,
/// 4x2 Quick Actions grid, and recent Invoices.
class HomeDashboardScreen extends ConsumerWidget {
  const HomeDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];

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

    final recentInvoices = invoices.take(6).toList();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final actionSurface = isDark ? KhataColors.darkCard : Colors.white;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        // Today Hero Card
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
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    DateFormat('EEE, MMM d, yyyy').format(now),
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.75),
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
                        : '${todayInvoices.length} ${s.isHi ? 'बिल आज बने' : 'bills today'}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Divider(color: Colors.white.withOpacity(0.18), height: 1),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _HeroStat(
                        icon: Icons.account_balance_wallet_outlined,
                        label: s.isHi ? 'मुनाफ़ा' : 'Profit',
                        value: '$symbol${todayProfit.toStringAsFixed(2)}',
                      ),
                      _HeroStat(
                        icon: Icons.shopping_cart_outlined,
                        label: s.isHi ? 'आइटम' : 'Items',
                        value: todayItems.toStringAsFixed(
                          todayItems % 1 == 0 ? 0 : 1,
                        ),
                      ),
                      _HeroStat(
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
        const SizedBox(height: 14),

        // Make your first bill / Quick Bill Banner
        Material(
          color: isDark ? const Color(0xFF281E1E) : const Color(0xFFFFF3F0),
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            onTap: () => products.isEmpty
                ? context.push('/ready-list')
                : context.push('/pos'),
            borderRadius: BorderRadius.circular(18),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: KhataColors.accentCoral,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.auto_awesome, color: Colors.white),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          products.isEmpty
                              ? (s.isHi
                                    ? 'तैयार लिस्ट से प्रोडक्ट चुनें'
                                    : 'Pick products from Ready List')
                              : (s.isHi
                                    ? 'पहला बिल बनाएँ'
                                    : 'Make your first bill'),
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          products.isEmpty
                              ? (s.isHi
                                    ? 'अपने बिज़नेस की कैटेगरी से 1-टैप में प्रोडक्ट्स जोड़ें।'
                                    : 'Add items from your niche template list in seconds.')
                              : (s.isHi
                                    ? '30 सेकंड में बिल बनाएँ और प्रिंट/शेयर करें।'
                                    : 'Takes 30 seconds. Sell items and print or share bill.'),
                          style: TextStyle(
                            fontSize: 12,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),

        // Quick Actions (4x2 Grid matching Khazana)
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
              onTap: () => _openAddProductChoice(context, s.isHi),
            ),
            _QuickActionTile(
              icon: Icons.shopping_cart_outlined,
              label: s.isHi ? 'तेज़ बिल (POS)' : 'Quick Sale',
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

        // Recent Invoices Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.brandIndigo.withOpacity(
                        0.10,
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        s.isHi ? 'ताज़ा बिल (Invoices)' : 'Invoices',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filled(
                      style: IconButton.styleFrom(
                        backgroundColor: KhataColors.brandIndigo,
                      ),
                      onPressed: () => context.push('/pos'),
                      icon: const Icon(
                        Icons.add,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (recentInvoices.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Center(
                      child: Text(
                        s.isHi
                            ? 'अभी कोई बिल नहीं है — Quick Sale दबाएँ'
                            : "You're all caught up",
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  for (final inv in recentInvoices)
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        '${inv.billNo} • ${inv.partyName}',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        DateFormat('dd MMM, hh:mm a').format(
                          DateTime.fromMillisecondsSinceEpoch(inv.createdAt),
                        ),
                      ),
                      trailing: Text(
                        '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  void _openAddProductChoice(BuildContext context, bool isHi) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFEEEFFE),
                child: Icon(
                  Icons.playlist_add_check_rounded,
                  color: KhataColors.brandIndigo,
                ),
              ),
              title: Text(
                isHi
                    ? 'तैयार लिस्ट से एक साथ जोड़ें'
                    : 'Pick from Ready Product List',
              ),
              subtitle: Text(
                isHi
                    ? '23 बिज़नेस कैटेगरी के 1,250+ आइटम'
                    : 'Select multiple items from your niche template',
              ),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/ready-list');
              },
            ),
            ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFE7F7F0),
                child: Icon(Icons.add_box_outlined, color: KhataColors.emerald),
              ),
              title: Text(
                isHi ? 'नया आइटम हाथ से जोड़ें' : 'Add Custom Product Manually',
              ),
              subtitle: Text(
                isHi
                    ? 'नाम, दाम, बारकोड व स्टॉक भरें'
                    : 'Enter name, price, barcode & GST',
              ),
              onTap: () {
                Navigator.pop(ctx);
                context.push('/product-form');
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _HeroStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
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
