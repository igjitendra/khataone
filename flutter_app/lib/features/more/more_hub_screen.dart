import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class MoreHubScreen extends ConsumerWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final expenses = ref.watch(expensesProvider).valueOrNull ?? [];

    final totalRev = invoices.fold(0.0, (a, b) => a + b.grandTotal);
    final totalExp = expenses.fold(0.0, (a, b) => a + b.amount);

    final tiles = [
      (
        title: s.isHi
            ? 'तैयार प्रोडक्ट कैटलॉग (Ready List)'
            : 'Ready Product Catalog (By Niche)',
        sub: s.isHi
            ? 'किराना, दवाखाना, बेकरी आदि 23 व्यापार के तैयार प्रोडक्ट जोड़ें'
            : 'Pick from 1,250+ ready items across 23 business types',
        icon: Icons.playlist_add_check_rounded,
        color: KhataColors.brandIndigo,
        route: '/ready-list',
      ),
      (
        title: s.isHi
            ? 'अनुमान, चालान व रिटर्न'
            : 'Estimates, Challans & Returns',
        sub: s.isHi
            ? '1-टैप में Estimate को बिल में बदलें'
            : 'Quotes, delivery challans & 1-tap convert to bill',
        icon: Icons.description_outlined,
        color: KhataColors.brandIndigo,
        route: '/documents',
      ),
      (
        title: s.isHi
            ? 'खरीद ऑर्डर व स्टॉक रिसीव'
            : 'Purchase Orders & Stock In',
        sub: s.isHi
            ? 'सप्लायर से स्टॉक खरीदें व इन्वेंटरी बढ़ाएँ'
            : 'Order from suppliers & receive stock directly',
        icon: Icons.local_shipping_outlined,
        color: KhataColors.amber,
        route: '/purchase-orders',
      ),
      (
        title: s.isHi
            ? 'स्टॉक मिलान व एक्सपायरी'
            : 'Stocktake & Expiry Tracker',
        sub: s.isHi
            ? 'फिजिकल गिनती, कम-स्टॉक व एक्सपायरी अलर्ट'
            : 'Physical count reconciliation & low-stock alerts',
        icon: Icons.fact_check_outlined,
        color: KhataColors.emerald,
        route: '/stocktake',
      ),
      (
        title: s.books,
        sub:
            '${s.isHi ? 'कुल बिक्री' : 'Sales'}: $symbol${totalRev.toStringAsFixed(0)} • ${s.isHi ? 'खर्च' : 'Exp'}: $symbol${totalExp.toStringAsFixed(0)}',
        icon: Icons.menu_book_rounded,
        color: KhataColors.brandNavy,
        route: '/books',
      ),
      (
        title: s.isHi
            ? 'टैक्स, GST व ZATCA रिपोर्ट'
            : 'Tax, GST & ZATCA Reports',
        sub: s.isHi
            ? 'स्लैब ब्रेकअप, HSN सारांश व CSV एक्सपोर्ट'
            : 'GSTR slab summary, HSN breakdown & ZATCA QR',
        icon: Icons.account_balance_outlined,
        color: KhataColors.emerald,
        route: '/tax-reports',
      ),
      (
        title: s.isHi ? 'ऑफ़र व लॉयल्टी पॉइंट्स' : 'Offers & Loyalty Points',
        sub: s.isHi
            ? 'डिस्काउंट नियम और ग्राहक पॉइंट्स'
            : 'Discount rules & customer reward points',
        icon: Icons.local_offer_outlined,
        color: KhataColors.accentCoral,
        route: '/offers',
      ),
      (
        title: s.isHi ? 'वैकल्पिक लोकल PIN लॉक' : 'Optional Local Counter PIN',
        sub: s.isHi
            ? 'काउंटर लॉक करने के लिए (कोई लॉगिन नहीं)'
            : 'Optional device counter lock (zero login)',
        icon: Icons.lock_outline,
        color: KhataColors.brandNavy,
        route: '/staff-pins',
      ),
      (
        title: s.printKit,
        sub: s.isHi
            ? 'बारकोड लेबल, प्राइस टैग व LAN प्रिंटर'
            : 'Barcode labels, price tags & ESC/POS printer',
        icon: Icons.style_rounded,
        color: KhataColors.accentCoral,
        route: '/printkit',
      ),
      (
        title: s.isHi ? 'CSV इम्पोर्ट / एक्सपोर्ट' : 'CSV Import & Export',
        sub: s.isHi
            ? 'एक्सेल/CSV से प्रोडक्ट्स अपलोड व डाउनलोड करें'
            : 'Bulk import or export catalog CSV offline',
        icon: Icons.table_view_outlined,
        color: KhataColors.brandIndigo,
        route: '/csv-import',
      ),
      (
        title: s.isHi
            ? 'व्यापार बदलें (Multi-Business)'
            : 'Businesses / Branches',
        sub: s.isHi
            ? 'एक ही डिवाइस में कई दुकानें मैनेज करें'
            : 'Switch or add local businesses (zero login)',
        icon: Icons.storefront_outlined,
        color: KhataColors.brandNavy,
        route: '/businesses',
      ),
      (
        title: s.settings,
        sub: s.isHi
            ? 'दुकान प्रोफाइल, GSTIN, UPI व लोकल बैकअप'
            : 'Shop profile, GSTIN, UPI & local backup',
        icon: Icons.settings_rounded,
        color: KhataColors.emerald,
        route: '/settings',
      ),
    ];

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          color: KhataColors.brandNavy,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  color: KhataColors.emeraldBright,
                  size: 32,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.isHi
                            ? 'KhataOne — 100% ऑफ़लाइन मोड'
                            : 'KhataOne — 100% Offline-First',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.isHi
                            ? 'बिना किसी लॉगिन के आपका पूरा डेटा सुरक्षित रूप से इसी डिवाइस की SQLite फ़ाइल में सेव है।'
                            : 'No login required. All bills, stock and khata stay safely in local SQLite on this device.',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.82),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final t in tiles)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: ListTile(
                onTap: () => context.push(t.route),
                leading: CircleAvatar(
                  backgroundColor: t.color.withOpacity(0.12),
                  child: Icon(t.icon, color: t.color),
                ),
                title: Text(
                  t.title,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(t.sub),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
          ),
      ],
    );
  }
}
