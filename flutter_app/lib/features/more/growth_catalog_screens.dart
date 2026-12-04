import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline Refer & Earn + Customer Referral Loyalty Tracker.
class ReferEarnScreen extends ConsumerWidget {
  const ReferEarnScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final shopName = biz?.name ?? 'My Shop';
    final code =
        'KHA-${shopName.replaceAll(RegExp(r'[^A-Za-z0-9]'), '').toUpperCase().padRight(4, 'X').substring(0, 4)}';
    final inviteText =
        'Visit $shopName for fresh stock & instant billing! Referral Code: $code';
    final referralsAsync = ref.watch(referralsProvider);
    final customers = (ref.watch(partiesProvider).valueOrNull ?? [])
        .where((pt) => pt.kind == 'customer')
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'रेफ़र व रिवॉर्ड (Refer & earn)' : 'Refer & earn',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => _showLogReferralDialog(context, ref, customers),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: Text(s.isHi ? 'रेफ़रल जोड़ें' : 'Log Referral'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              children: [
                const Icon(
                  Icons.volunteer_activism_outlined,
                  color: Colors.white,
                  size: 38,
                ),
                const SizedBox(height: 8),
                Text(
                  s.isHi
                      ? 'अपने ग्राहकों को रिवॉर्ड दें और दुकान बढ़ाएँ'
                      : 'Grow $shopName with Customer Referrals',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  s.isHi
                      ? 'जब ग्राहक किसी मित्र को लाएँ, तो उन्हें लॉयल्टी पॉइंट्स बोनस दें।'
                      : 'Share your shop referral code and award automatic bonus loyalty points.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.82),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: QrImageView(
                    data: inviteText,
                    size: 120,
                    backgroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'CODE: $code',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: inviteText),
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Referral invite copied!'),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Copy'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.accentCoral,
                        ),
                        onPressed: () => Share.share(inviteText),
                        icon: const Icon(Icons.share_outlined, size: 18),
                        label: const Text('Share Invite'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.isHi ? 'ग्राहक रेफ़रल इतिहास' : 'Customer Referrals Log',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          referralsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Center(child: Text('Error: $e')),
            data: (list) {
              if (list.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'No customer referrals logged yet. Tap "Log Referral" to reward a referrer with bonus loyalty points.',
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  for (final r in list) ...[
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0x1F2FB27C),
                          child: Icon(
                            Icons.stars_rounded,
                            color: KhataColors.emerald,
                          ),
                        ),
                        title: Text(
                          '${r.referrerName} → ${r.referredName}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${r.phone.isNotEmpty ? '${r.phone} • ' : ''}'
                          '${DateFormat('dd MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(r.createdAt))}',
                        ),
                        trailing: Chip(label: Text('+${r.bonusPoints} pts')),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showLogReferralDialog(
    BuildContext context,
    WidgetRef ref,
    List<PartyAccount> customers,
  ) async {
    PartyAccount? selectedReferrer = customers.isNotEmpty
        ? customers.first
        : null;
    final referrerNameCtrl = TextEditingController(
      text: selectedReferrer?.name ?? '',
    );
    final referredNameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final ptsCtrl = TextEditingController(text: '50');

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Log Customer Referral'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (customers.isNotEmpty) ...[
                  DropdownButtonFormField<String?>(
                    value: selectedReferrer?.id,
                    decoration: const InputDecoration(
                      labelText: 'Referred By (Existing Customer)',
                    ),
                    items: [
                      for (final c in customers)
                        DropdownMenuItem(value: c.id, child: Text(c.name)),
                      const DropdownMenuItem(
                        value: null,
                        child: Text('Other / Walk-in'),
                      ),
                    ],
                    onChanged: (id) {
                      setState(() {
                        selectedReferrer = id == null
                            ? null
                            : customers.firstWhere((e) => e.id == id);
                        if (selectedReferrer != null) {
                          referrerNameCtrl.text = selectedReferrer!.name;
                        }
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                ],
                if (selectedReferrer == null) ...[
                  TextField(
                    controller: referrerNameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Referrer Name *',
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                TextField(
                  controller: referredNameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'New Friend / Customer Name *',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Friend Phone'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ptsCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Bonus Loyalty Points',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                if (referrerNameCtrl.text.trim().isEmpty ||
                    referredNameCtrl.text.trim().isEmpty) {
                  return;
                }
                await ref
                    .read(referralsProvider.notifier)
                    .addReferral(
                      ReferralEntry(
                        id: '${DateTime.now().millisecondsSinceEpoch}',
                        referrerPartyId: selectedReferrer?.id,
                        referrerName: referrerNameCtrl.text.trim(),
                        referredName: referredNameCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        bonusPoints: int.tryParse(ptsCtrl.text) ?? 50,
                        createdAt: DateTime.now().millisecondsSinceEpoch,
                      ),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save & Award Points'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Offline Online Catalog & Self-Contained HTML Storefront Builder.
class OnlineCatalogScreen extends ConsumerStatefulWidget {
  const OnlineCatalogScreen({super.key});

  @override
  ConsumerState<OnlineCatalogScreen> createState() =>
      _OnlineCatalogScreenState();
}

class _OnlineCatalogScreenState extends ConsumerState<OnlineCatalogScreen> {
  final _taglineCtrl = TextEditingController();
  final _waCtrl = TextEditingController();
  final _deliveryCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _taglineCtrl.dispose();
    _waCtrl.dispose();
    _deliveryCtrl.dispose();
    super.dispose();
  }

  String _escapeHtml(String v) => v
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;');

  Future<void> _exportHtmlCatalog(
    BusinessProfile? biz,
    OnlineCatalogPrefs prefs,
    List<ProductItem> visibleProducts,
  ) async {
    final shopName = biz?.name ?? 'KhataOne Shop';
    final symbol = biz?.currencySymbol ?? '₹';
    final wa = prefs.whatsapp.replaceAll(RegExp(r'[^0-9]'), '');
    final itemsJson = jsonEncode([
      for (final item in visibleProducts)
        {
          'id': item.id,
          'name': item.name,
          'category': item.category,
          'price': item.sellPrice,
          'mrp': item.mrp,
          'unit': item.unit,
          'inStock': !item.isOutOfStock,
        },
    ]);

    final html =
        '''<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8" />
<meta name="viewport" content="width=device-width, initial-scale=1" />
<title>${_escapeHtml(shopName)} — Catalog</title>
<style>
  body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; margin: 0; background: #f2f3f8; color: #141726; }
  header { background: linear-gradient(135deg, #424EC9, #1D254C); color: #fff; padding: 20px 16px; }
  h1 { margin: 0 0 6px; font-size: 22px; }
  .sub { opacity: .88; font-size: 13px; margin: 0; }
  .wrap { max-width: 820px; margin: 0 auto; padding: 14px; }
  input { width: 100%; box-sizing: border-box; padding: 12px 14px; border-radius: 12px; border: 1px solid #d9dce8; font-size: 14px; margin-bottom: 12px; }
  .grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(170px, 1fr)); gap: 10px; }
  .card { background: #fff; border-radius: 14px; padding: 12px; border: 1px solid #e6e8f0; display: flex; flex-direction: column; justify-content: space-between; }
  .cat { font-size: 11px; color: #6B7488; margin-bottom: 4px; }
  .name { font-weight: 700; font-size: 14px; margin-bottom: 8px; }
  .price { font-weight: 800; color: #424EC9; font-size: 16px; }
  .btn { margin-top: 8px; background: #424EC9; color: #fff; border: 0; border-radius: 10px; padding: 8px; font-weight: 700; cursor: pointer; }
  .bar { position: sticky; bottom: 12px; background: #1D254C; color: #fff; padding: 12px 16px; border-radius: 16px; display: flex; justify-content: space-between; align-items: center; margin-top: 16px; }
  .wa { background: #2FB27C; color: #fff; border: 0; border-radius: 10px; padding: 10px 14px; font-weight: 800; cursor: pointer; }
</style>
</head>
<body>
<header>
  <div class="wrap">
    <h1>${_escapeHtml(shopName)}</h1>
    <p class="sub">${_escapeHtml(prefs.tagline)}</p>
    <p class="sub" style="margin-top:4px;">${_escapeHtml(prefs.deliveryNote)}</p>
  </div>
</header>
<div class="wrap">
  <input id="q" placeholder="Search products..." oninput="render()" />
  <div id="grid" class="grid"></div>
  <div class="bar">
    <div><strong id="cnt">0 items</strong> • <span id="tot">${_escapeHtml(symbol)}0</span></div>
    <button class="wa" onclick="orderWa()">Order on WhatsApp</button>
  </div>
</div>
<script>
const ITEMS = $itemsJson;
const SYM = ${jsonEncode(symbol)};
const WA = ${jsonEncode(wa)};
const SHOP = ${jsonEncode(shopName)};
const cart = {};
function add(id){ cart[id] = (cart[id]||0)+1; renderBar(); }
function renderBar(){
  let c=0, t=0;
  for (const it of ITEMS){ const q = cart[it.id]||0; c+=q; t+=q*it.price; }
  document.getElementById('cnt').textContent = c + ' items';
  document.getElementById('tot').textContent = SYM + t.toFixed(0);
}
function render(){
  const q = document.getElementById('q').value.toLowerCase();
  const list = ITEMS.filter(x => x.name.toLowerCase().includes(q) || x.category.toLowerCase().includes(q));
  document.getElementById('grid').innerHTML = list.map(it =>
    '<div class="card"><div><div class="cat">'+it.category+'</div><div class="name">'+it.name+'</div></div>' +
    '<div><div class="price">'+SYM+it.price+' <small>/'+it.unit+'</small></div>' +
    '<button class="btn" onclick="add(\\''+it.id+'\\')">+ Add</button></div></div>'
  ).join('');
}
function orderWa(){
  const lines = ['Hello '+SHOP+', I would like to order:'];
  let t=0;
  for (const it of ITEMS){ const q = cart[it.id]||0; if(q>0){ lines.push('- '+it.name+' x '+q+' = '+SYM+(q*it.price)); t+=q*it.price; } }
  if (lines.length === 1) return;
  lines.push('Total: '+SYM+t);
  const url = (WA ? 'https://wa.me/'+WA : 'https://wa.me/') + '?text=' + encodeURIComponent(lines.join('\\n'));
  window.open(url, '_blank');
}
render();
</script>
</body>
</html>''';

    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_catalog_${DateTime.now().millisecondsSinceEpoch}.html',
      ),
    );
    await outFile.writeAsString(html);
    await Share.shareXFiles([
      XFile(outFile.path),
    ], text: '$shopName — Interactive Digital Catalog (.html)');
  }

  Future<void> _shareWhatsAppMenu(
    BusinessProfile? biz,
    OnlineCatalogPrefs prefs,
    List<ProductItem> visibleProducts,
  ) async {
    final shopName = biz?.name ?? 'My Shop';
    final symbol = biz?.currencySymbol ?? '₹';
    final buf = StringBuffer('*$shopName — Product Catalog*\n');
    if (prefs.tagline.isNotEmpty) buf.writeln(prefs.tagline);
    buf.writeln('');
    for (final item in visibleProducts.take(60)) {
      buf.writeln(
        '• ${item.name} — $symbol${item.sellPrice.toStringAsFixed(0)}/${item.unit}',
      );
    }
    if (visibleProducts.length > 60) {
      buf.writeln('...and ${visibleProducts.length - 60} more items!');
    }
    if (prefs.deliveryNote.isNotEmpty) {
      buf.writeln('\n${prefs.deliveryNote}');
    }
    await Share.share(buf.toString());
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final prefsAsync = ref.watch(onlineCatalogPrefsProvider);

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'ऑनलाइन कैटलॉग (Online catalog)' : 'Online catalog',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          bottom: TabBar(
            tabs: [
              Tab(text: s.isHi ? 'स्टोरफ्रंट व शेयर' : 'Storefront'),
              Tab(text: s.isHi ? 'प्रोडक्ट चुनें' : 'Products'),
              Tab(text: s.isHi ? 'ग्राहक व्यू' : 'Preview'),
            ],
          ),
        ),
        body: prefsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('Error: $e')),
          data: (prefs) {
            if (!_loaded) {
              _loaded = true;
              _taglineCtrl.text = prefs.tagline;
              _waCtrl.text = prefs.whatsapp.isNotEmpty
                  ? prefs.whatsapp
                  : (biz?.phone ?? '');
              _deliveryCtrl.text = prefs.deliveryNote;
            }
            final hidden = prefs.hiddenProductIds.toSet();
            final visibleProducts = products
                .where((item) => !hidden.contains(item.id))
                .toList();

            return TabBarView(
              children: [
                // Tab 1: Storefront & Export
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Card(
                      child: SwitchListTile(
                        title: const Text(
                          'Enable Digital Catalog',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          '${visibleProducts.length} of ${products.length} products listed',
                        ),
                        value: prefs.enabled,
                        onChanged: (v) => ref
                            .read(onlineCatalogPrefsProvider.notifier)
                            .save(prefs.copyWith(enabled: v)),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _taglineCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Store Tagline',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _waCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'WhatsApp Order Number (with country code)',
                        hintText: '919876543210',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _deliveryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Delivery / Pickup Note',
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KhataColors.brandIndigo,
                      ),
                      onPressed: () async {
                        await ref
                            .read(onlineCatalogPrefsProvider.notifier)
                            .save(
                              prefs.copyWith(
                                tagline: _taglineCtrl.text.trim(),
                                whatsapp: _waCtrl.text.trim(),
                                deliveryNote: _deliveryCtrl.text.trim(),
                              ),
                            );
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Catalog settings saved!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_outlined),
                      label: const Text('Save Storefront Settings'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: visibleProducts.isEmpty
                                ? null
                                : () => _exportHtmlCatalog(
                                    biz,
                                    prefs,
                                    visibleProducts,
                                  ),
                            icon: const Icon(Icons.html_rounded),
                            label: const Text('Export HTML Store'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: visibleProducts.isEmpty
                                ? null
                                : () => _shareWhatsAppMenu(
                                    biz,
                                    prefs,
                                    visibleProducts,
                                  ),
                            icon: const Icon(Icons.share_outlined),
                            label: const Text('Share Price List'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // Tab 2: Toggle Product Visibility
                products.isEmpty
                    ? const Center(child: Text('Add products first.'))
                    : ListView.separated(
                        padding: const EdgeInsets.all(14),
                        itemCount: products.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 6),
                        itemBuilder: (_, idx) {
                          final item = products[idx];
                          final isVisible = !hidden.contains(item.id);
                          return Card(
                            child: SwitchListTile(
                              title: Text(
                                item.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '$symbol${item.sellPrice.toStringAsFixed(0)}/${item.unit} • ${item.category}',
                              ),
                              value: isVisible,
                              onChanged: (v) {
                                final next = Set<String>.from(hidden);
                                if (v) {
                                  next.remove(item.id);
                                } else {
                                  next.add(item.id);
                                }
                                ref
                                    .read(onlineCatalogPrefsProvider.notifier)
                                    .save(
                                      prefs.copyWith(
                                        hiddenProductIds: next.toList(),
                                      ),
                                    );
                              },
                            ),
                          );
                        },
                      ),

                // Tab 3: Customer Storefront Live Preview
                ListView(
                  padding: const EdgeInsets.all(14),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            KhataColors.brandIndigo,
                            KhataColors.brandNavy,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            biz?.name ?? s.appName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            prefs.tagline,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.85),
                              fontSize: 12.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            prefs.deliveryNote,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.75),
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleProducts.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            mainAxisSpacing: 8,
                            crossAxisSpacing: 8,
                            childAspectRatio: 1.25,
                          ),
                      itemBuilder: (_, idx) {
                        final item = visibleProducts[idx];
                        return Card(
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.category,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Expanded(
                                  child: Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$symbol${item.sellPrice.toStringAsFixed(0)} / ${item.unit}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                    color: KhataColors.brandIndigo,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Batch Multi-Product Barcode, QR & MRP Label Printer (`Print labels` ADD-ON).
class PrintLabelsScreen extends ConsumerStatefulWidget {
  const PrintLabelsScreen({super.key});

  @override
  ConsumerState<PrintLabelsScreen> createState() => _PrintLabelsScreenState();
}

class _PrintLabelsScreenState extends ConsumerState<PrintLabelsScreen> {
  final Map<String, int> _qtyById = {};
  ProductLabelStyle _style = ProductLabelStyle.classic;
  String _sheetLayout = 'a4_24'; // a4_24 | a4_40 | roll_50x30 | roll_38x25
  bool _showShopName = true;
  bool _showBarcode = true;
  bool _showPrice = true;
  bool _printing = false;

  Future<void> _printBatchPdf(
    BusinessProfile? biz,
    List<ProductItem> products,
  ) async {
    final labels = <ProductItem>[];
    for (final item in products) {
      final qty = _qtyById[item.id] ?? 0;
      for (int i = 0; i < qty; i++) {
        labels.add(item);
      }
    }
    if (labels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 1 product label.')),
      );
      return;
    }

    setState(() => _printing = true);
    try {
      final doc = pw.Document();
      final shopName = biz?.name ?? 'KhataOne';
      final pdfSymbol = (biz == null || biz.currencySymbol == '₹')
          ? 'Rs.'
          : biz.currencyCode;

      pw.Widget buildLabelBox(ProductItem item, double fontScale) {
        final code = item.barcode.isNotEmpty
            ? item.barcode
            : (item.sku.isNotEmpty
                  ? item.sku
                  : item.id.substring(0, item.id.length.clamp(0, 8)));
        final labelName = item.name.length > 32
            ? '${item.name.substring(0, 30)}..'
            : item.name;
        return pw.Container(
          padding: const pw.EdgeInsets.all(4),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(
              width: _style == ProductLabelStyle.bold ? 1.5 : 0.7,
            ),
            borderRadius: _style == ProductLabelStyle.sticker
                ? const pw.BorderRadius.all(pw.Radius.circular(6))
                : null,
          ),
          child: pw.Column(
            mainAxisAlignment: pw.MainAxisAlignment.center,
            children: [
              if (_showShopName)
                pw.Text(
                  shopName,
                  style: pw.TextStyle(fontSize: 6.5 * fontScale),
                ),
              pw.Text(
                labelName,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                  fontSize: 8 * fontScale,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              if (_showBarcode) ...[
                pw.SizedBox(height: 2),
                pw.BarcodeWidget(
                  barcode: pw.Barcode.code128(),
                  data: code,
                  width: 34 * PdfPageFormat.mm * fontScale,
                  height: 8 * PdfPageFormat.mm * fontScale,
                ),
              ],
              if (_showPrice)
                pw.Text(
                  'MRP $pdfSymbol${item.sellPrice.toStringAsFixed(0)}',
                  style: pw.TextStyle(
                    fontSize: 9.5 * fontScale,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
            ],
          ),
        );
      }

      if (_sheetLayout == 'roll_50x30' || _sheetLayout == 'roll_38x25') {
        final w = _sheetLayout == 'roll_50x30' ? 50.0 : 38.0;
        final h = _sheetLayout == 'roll_50x30' ? 30.0 : 25.0;
        for (final item in labels) {
          doc.addPage(
            pw.Page(
              pageFormat: PdfPageFormat(
                w * PdfPageFormat.mm,
                h * PdfPageFormat.mm,
                marginAll: 1.5 * PdfPageFormat.mm,
              ),
              build: (_) => pw.Center(
                child: buildLabelBox(
                  item,
                  _sheetLayout == 'roll_50x30' ? 1.0 : 0.8,
                ),
              ),
            ),
          );
        }
      } else {
        final cols = _sheetLayout == 'a4_40' ? 4 : 3;
        final rows = _sheetLayout == 'a4_40' ? 10 : 8;
        final perPage = cols * rows;
        final cellHeight = _sheetLayout == 'a4_40' ? 68.0 : 88.0;
        final fontScale = _sheetLayout == 'a4_40' ? 0.82 : 1.0;

        for (int start = 0; start < labels.length; start += perPage) {
          final chunk = labels.skip(start).take(perPage).toList();
          final rowWidgets = <pw.Widget>[];
          for (int r = 0; r < rows; r++) {
            final rowStart = r * cols;
            if (rowStart >= chunk.length) break;
            rowWidgets.add(
              pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  children: [
                    for (int c = 0; c < cols; c++) ...[
                      if (c > 0) pw.SizedBox(width: 6),
                      pw.Expanded(
                        child: (rowStart + c) < chunk.length
                            ? pw.SizedBox(
                                height: cellHeight,
                                child: buildLabelBox(
                                  chunk[rowStart + c],
                                  fontScale,
                                ),
                              )
                            : pw.SizedBox(height: cellHeight),
                      ),
                    ],
                  ],
                ),
              ),
            );
          }
          doc.addPage(
            pw.Page(
              pageFormat: PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(10 * PdfPageFormat.mm),
              build: (_) => pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: rowWidgets,
              ),
            ),
          );
        }
      }

      await Printing.layoutPdf(onLayout: (_) async => doc.save());
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final totalLabels = _qtyById.values.fold<int>(0, (a, b) => a + b);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'प्रिंट लेबल्स (Print labels)' : 'Print labels',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (products.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  if (totalLabels > 0) {
                    _qtyById.clear();
                  } else {
                    for (final item in products) {
                      _qtyById[item.id] = 1;
                    }
                  }
                });
              },
              child: Text(totalLabels > 0 ? 'Clear' : 'Select All'),
            ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: KhataColors.brandIndigo,
              minimumSize: const Size.fromHeight(48),
            ),
            onPressed: (_printing || totalLabels == 0)
                ? null
                : () => _printBatchPdf(biz, products),
            icon: const Icon(Icons.print_outlined),
            label: Text(
              _printing
                  ? 'Building PDF...'
                  : 'Print / Save $totalLabels Label${totalLabels == 1 ? '' : 's'} PDF',
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
        children: [
          DropdownButtonFormField<String>(
            value: _sheetLayout,
            decoration: const InputDecoration(labelText: 'Label Sheet / Roll'),
            items: const [
              DropdownMenuItem(
                value: 'a4_24',
                child: Text('A4 Sheet — 24 labels (3×8)'),
              ),
              DropdownMenuItem(
                value: 'a4_40',
                child: Text('A4 Sheet — 40 labels (4×10)'),
              ),
              DropdownMenuItem(
                value: 'roll_50x30',
                child: Text('Thermal Roll — 50×30mm'),
              ),
              DropdownMenuItem(
                value: 'roll_38x25',
                child: Text('Thermal Roll — 38×25mm'),
              ),
            ],
            onChanged: (v) => setState(() => _sheetLayout = v ?? 'a4_24'),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: ProductLabelStyle.values.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, idx) {
                final st = ProductLabelStyle.values[idx];
                return ChoiceChip(
                  label: Text(st.label, style: const TextStyle(fontSize: 12)),
                  selected: _style == st,
                  onSelected: (_) => setState(() => _style = st),
                );
              },
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              FilterChip(
                label: const Text('Shop Name'),
                selected: _showShopName,
                onSelected: (v) => setState(() => _showShopName = v),
              ),
              FilterChip(
                label: const Text('Barcode'),
                selected: _showBarcode,
                onSelected: (v) => setState(() => _showBarcode = v),
              ),
              FilterChip(
                label: const Text('Price / MRP'),
                selected: _showPrice,
                onSelected: (v) => setState(() => _showPrice = v),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${s.isHi ? 'प्रोडक्ट और लेबल संख्या चुनें' : 'Pick Products & Copies'} (${products.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (products.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No products yet. Add products first.'),
              ),
            )
          else
            for (final item in products) ...[
              Card(
                child: ListTile(
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '$symbol${item.sellPrice.toStringAsFixed(0)} • ${item.barcode.isNotEmpty ? item.barcode : (item.sku.isNotEmpty ? item.sku : 'Auto Code')}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          final cur = _qtyById[item.id] ?? 0;
                          if (cur <= 1) {
                            setState(() => _qtyById.remove(item.id));
                          } else {
                            setState(() => _qtyById[item.id] = cur - 1);
                          }
                        },
                      ),
                      Text(
                        '${_qtyById[item.id] ?? 0}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: KhataColors.brandIndigo,
                        ),
                        onPressed: () {
                          final cur = _qtyById[item.id] ?? 0;
                          setState(() => _qtyById[item.id] = cur + 1);
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
            ],
        ],
      ),
    );
  }
}

/// Store Connect Hub: CSV/Excel, Google Sheets, WooCommerce & Shopify Catalog Sync.
class StoreConnectScreen extends ConsumerStatefulWidget {
  const StoreConnectScreen({super.key});

  @override
  ConsumerState<StoreConnectScreen> createState() => _StoreConnectScreenState();
}

class _StoreConnectScreenState extends ConsumerState<StoreConnectScreen> {
  final _sheetCtrl = TextEditingController();
  final _wooUrlCtrl = TextEditingController();
  final _wooKeyCtrl = TextEditingController();
  final _wooSecretCtrl = TextEditingController();
  final _shopifyCtrl = TextEditingController();
  bool _loaded = false;
  bool _syncing = false;

  @override
  void dispose() {
    _sheetCtrl.dispose();
    _wooUrlCtrl.dispose();
    _wooKeyCtrl.dispose();
    _wooSecretCtrl.dispose();
    _shopifyCtrl.dispose();
    super.dispose();
  }

  Future<String> _httpGet(String url, {Map<String, String>? headers}) async {
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 10);
    try {
      final req = await client.getUrl(Uri.parse(url));
      headers?.forEach((k, v) => req.headers.add(k, v));
      final res = await req.close();
      final body = await utf8.decoder.bind(res).join();
      if (res.statusCode >= 400) {
        throw HttpException('HTTP ${res.statusCode}: $body');
      }
      return body;
    } finally {
      client.close();
    }
  }

  Future<void> _importGoogleSheet() async {
    var url = _sheetCtrl.text.trim();
    if (url.isEmpty) return;
    if (url.contains('/edit')) {
      url = '${url.split('/edit').first}/export?format=csv';
    }
    setState(() => _syncing = true);
    try {
      final csv = await _httpGet(url);
      final biz = await ref.read(businessProvider.future);
      final count = await ref
          .read(khataDbProvider)
          .importProductsCsv(biz.id, csv);
      ref.invalidate(productsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported $count products from Google Sheet!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Google Sheet sync failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _importWooCommerce() async {
    var base = _wooUrlCtrl.text.trim();
    final key = _wooKeyCtrl.text.trim();
    final sec = _wooSecretCtrl.text.trim();
    if (base.isEmpty) return;
    if (!base.startsWith('https://')) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Store URL must start with https:// to keep keys safe.',
          ),
        ),
      );
      return;
    }
    if (base.endsWith('/')) base = base.substring(0, base.length - 1);
    setState(() => _syncing = true);
    try {
      final apiUrl =
          '$base/wp-json/wc/v3/products?per_page=50&consumer_key=${Uri.encodeQueryComponent(key)}&consumer_secret=${Uri.encodeQueryComponent(sec)}';
      final body = await _httpGet(apiUrl);
      final list = jsonDecode(body) as List<dynamic>;
      final biz = await ref.read(businessProvider.future);
      final items = <ProductItem>[];
      for (final raw in list) {
        final m = raw as Map<String, dynamic>;
        final name = (m['name'] as String?) ?? '';
        if (name.isEmpty) continue;
        final cats = m['categories'] as List<dynamic>? ?? [];
        final catName = cats.isNotEmpty
            ? ((cats.first as Map)['name'] as String? ?? 'General')
            : 'General';
        final price = double.tryParse('${m['price'] ?? '0'}') ?? 0;
        final regPrice =
            double.tryParse('${m['regular_price'] ?? price}') ?? price;
        final stock = (m['stock_quantity'] as num?)?.toDouble() ?? 10.0;
        items.add(
          ProductItem(
            id: '',
            businessId: biz.id,
            category: catName,
            name: name,
            sku: (m['sku'] as String?) ?? '',
            sellPrice: price,
            mrp: regPrice,
            stockQty: stock,
          ),
        );
      }
      await ref.read(productsProvider.notifier).saveProductsBatch(items);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Imported ${items.length} WooCommerce items!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('WooCommerce sync failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  Future<void> _importShopify() async {
    var domain = _shopifyCtrl.text.trim();
    if (domain.isEmpty) return;
    if (!domain.startsWith('http')) domain = 'https://$domain';
    if (domain.endsWith('/')) domain = domain.substring(0, domain.length - 1);
    setState(() => _syncing = true);
    try {
      final body = await _httpGet('$domain/products.json?limit=50');
      final decoded = jsonDecode(body) as Map<String, dynamic>;
      final list = (decoded['products'] as List<dynamic>?) ?? [];
      final biz = await ref.read(businessProvider.future);
      final items = <ProductItem>[];
      for (final raw in list) {
        final m = raw as Map<String, dynamic>;
        final title = (m['title'] as String?) ?? '';
        if (title.isEmpty) continue;
        final variants = (m['variants'] as List<dynamic>?) ?? [];
        final firstVar = variants.isNotEmpty
            ? variants.first as Map<String, dynamic>
            : <String, dynamic>{};
        final price = double.tryParse('${firstVar['price'] ?? '0'}') ?? 0;
        items.add(
          ProductItem(
            id: '',
            businessId: biz.id,
            category: ((m['product_type'] as String?)?.isNotEmpty == true)
                ? m['product_type'] as String
                : 'General',
            name: title,
            sku: (firstVar['sku'] as String?) ?? '',
            barcode: (firstVar['barcode'] as String?) ?? '',
            sellPrice: price,
            mrp: price,
            stockQty: 10,
          ),
        );
      }
      await ref.read(productsProvider.notifier).saveProductsBatch(items);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Imported ${items.length} Shopify items!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Shopify import failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final prefsAsync = ref.watch(storeConnectPrefsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'स्टोर कनेक्ट (Store Connect)' : 'Store Connect',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (prefs) {
          if (!_loaded) {
            _loaded = true;
            _sheetCtrl.text = prefs.sheetUrl;
            _wooUrlCtrl.text = prefs.wooUrl;
            _wooKeyCtrl.text = prefs.wooKey;
            _wooSecretCtrl.text = prefs.wooSecret;
            _shopifyCtrl.text = prefs.shopifyDomain;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              Card(
                child: ListTile(
                  onTap: () => context.push('/csv-import'),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFECEEFA),
                    child: Icon(
                      Icons.table_view_outlined,
                      color: KhataColors.brandIndigo,
                    ),
                  ),
                  title: const Text(
                    'CSV / Excel Spreadsheet Import',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: const Text(
                    'Import or export product catalog offline (.csv)',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 12),

              // Google Sheets
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Google Sheets Sync',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Paste a public Google Sheet URL (columns: name, category, sku, barcode, hsn, unit, cost_price, sell_price, tax_rate, stock_qty).',
                        style: TextStyle(
                          fontSize: 12,
                          color: KhataColors.mutedSlate,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _sheetCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Google Sheet URL',
                          hintText:
                              'https://docs.google.com/spreadsheets/d/...',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref
                                    .read(storeConnectPrefsProvider.notifier)
                                    .save(
                                      prefs.copyWith(
                                        sheetUrl: _sheetCtrl.text.trim(),
                                      ),
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Sheet URL saved'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Save URL'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: KhataColors.brandIndigo,
                              ),
                              onPressed: _syncing ? null : _importGoogleSheet,
                              child: const Text('Fetch & Import'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // WooCommerce
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'WooCommerce Store',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _wooUrlCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Store URL (https://...)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _wooKeyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Consumer Key (ck_...)',
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _wooSecretCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Consumer Secret (cs_...)',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref
                                    .read(storeConnectPrefsProvider.notifier)
                                    .save(
                                      prefs.copyWith(
                                        wooUrl: _wooUrlCtrl.text.trim(),
                                        wooKey: _wooKeyCtrl.text.trim(),
                                        wooSecret: _wooSecretCtrl.text.trim(),
                                      ),
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('WooCommerce config saved'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Save Keys'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: KhataColors.brandIndigo,
                              ),
                              onPressed: _syncing ? null : _importWooCommerce,
                              child: const Text('Import Products'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Shopify
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Shopify Storefront',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _shopifyCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Store Domain',
                          hintText: 'mystore.myshopify.com',
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () async {
                                await ref
                                    .read(storeConnectPrefsProvider.notifier)
                                    .save(
                                      prefs.copyWith(
                                        shopifyDomain: _shopifyCtrl.text.trim(),
                                      ),
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Shopify domain saved'),
                                    ),
                                  );
                                }
                              },
                              child: const Text('Save Domain'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: KhataColors.brandIndigo,
                              ),
                              onPressed: _syncing ? null : _importShopify,
                              child: const Text('Import Catalog'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Offline Help, Searchable FAQs & Local Diagnostics Screen.
class HelpSupportScreen extends ConsumerStatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  ConsumerState<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends ConsumerState<HelpSupportScreen> {
  final _searchCtrl = TextEditingController();

  static const _faqs = [
    (
      q: 'Where is my data stored?',
      a: '100% of your shops, products, parties, bills, expenses & settings stay locally on your device in an offline SQLite database (WAL mode). No internet or login is ever required.',
    ),
    (
      q: 'How do I make a sale?',
      a: 'Tap Quick Sale on Home, Scan in the bottom center bar, or tap + next to items on the Products tab, then open View Cart to collect Cash, UPI QR, Card, or Pay Later (Udhar).',
    ),
    (
      q: 'How do I add products quickly?',
      a: 'Open Products → Ready List to pick from 1,250+ pre-built items across 23 business types, or use CSV Import / Store Connect.',
    ),
    (
      q: 'How do I connect a thermal receipt printer?',
      a: 'Go to Manage → Hardware, enter your 58mm or 80mm Wi-Fi/LAN printer IP (port 9100), save, and tap Test Print. System PDF printing also works with any Bluetooth/USB print service.',
    ),
    (
      q: 'How do I print barcode or MRP labels?',
      a: 'Open Manage → Print labels, select products and copy counts, choose A4 sheet or thermal roll, and tap Print / Save PDF.',
    ),
    (
      q: 'How do I set GST / VAT / ZATCA tax?',
      a: 'Go to Manage → Shop settings, pick your Tax Mode (India GST, UAE VAT, Saudi ZATCA, or No Tax), and enter your GSTIN / VAT ID.',
    ),
    (
      q: 'How do I track customer Udhar (dues)?',
      a: 'When billing a customer, choose Pay Later or Partial payment. All balances appear in Home ("You\'ll get") and Parties & Khata where you can settle payments.',
    ),
    (
      q: 'How do I close the day?',
      a: 'Open Manage → Books (or Day Book), tap Reconcile on Close Day, count physical drawer cash, and confirm to save a permanent Day Closing record.',
    ),
    (
      q: 'How do I move data to a new phone?',
      a: 'Use Manage → Backup & Restore to export and share a .khataone / .json backup, or use Manage → Multi-device sync over local Wi-Fi.',
    ),
    (
      q: 'How do I recover a deleted item?',
      a: 'Go to Manage → Recycle bin and tap Restore next to any deleted product, party, invoice, offer, or staff member.',
    ),
  ];

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final db = ref.watch(khataDbProvider);
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = _faqs
        .where(
          (f) =>
              q.isEmpty ||
              f.q.toLowerCase().contains(q) ||
              f.a.toLowerCase().contains(q),
        )
        .toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'सहायता व FAQ (Help & support)' : 'Help & support',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
        children: [
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: s.isHi ? 'सवाल खोजें...' : 'How can we help?',
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              onTap: () => context.push('/onboarding'),
              leading: const CircleAvatar(
                backgroundColor: Color(0xFFECEEFA),
                child: Icon(
                  Icons.auto_fix_high_outlined,
                  color: KhataColors.brandIndigo,
                ),
              ),
              title: Text(
                s.isHi ? 'दुकान सेटअप विज़ार्ड फिर चलाएँ' : 'Shop Setup Wizard',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Change business category, currency or GST setup',
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.isHi ? 'अक्सर पूछे जाने वाले सवाल' : 'Frequently Asked Questions',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final faq in filtered) ...[
            Card(
              child: ExpansionTile(
                title: Text(
                  faq.q,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                children: [
                  Text(
                    faq.a,
                    style: const TextStyle(fontSize: 13, height: 1.4),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
          ],
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'System Diagnostics',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Engine: ${db.native.isLoaded ? 'Rust Native Core FFI (Loaded)' : 'SQLite + Pure Dart Fallback'}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final path = await db.exportJsonBackup();
                      await Share.shareXFiles([
                        XFile(path),
                      ], text: 'KhataOne Diagnostics Snapshot');
                    },
                    icon: const Icon(Icons.bug_report_outlined),
                    label: const Text('Export Diagnostics Snapshot'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Offline About Screen.
class AboutAppScreen extends ConsumerWidget {
  const AboutAppScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final db = ref.watch(khataDbProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? '${s.appName} के बारे में' : 'About ${s.appName}',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 30,
                  backgroundColor: Colors.white,
                  child: Icon(
                    Icons.storefront_rounded,
                    color: KhataColors.brandIndigo,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  s.appName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0 • 100% Offline-First POS & Khata',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.84),
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(
                    Icons.lock_open_rounded,
                    color: KhataColors.emerald,
                  ),
                  title: Text(
                    'Zero Login & Zero Subscriptions',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'Every POS, GST, PrintKit, Staff & Sync tool works offline on your device without any account.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(
                    Icons.memory_rounded,
                    color: KhataColors.brandIndigo,
                  ),
                  title: const Text(
                    'Storage & Native Engine',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    db.native.isLoaded
                        ? 'SQLite WAL + Rust Core Native FFI Active'
                        : 'SQLite WAL + Pure Dart Core Active',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: const Text(
                    'Open-Source Licenses',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => showLicensePage(
                    context: context,
                    applicationName: s.appName,
                    applicationVersion: '1.0.0',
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
