import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// PrintKit Studio (Barcode Labels, UPI Standee, Promo Poster) & Thermal Hardware Settings.
class PrintKitScreen extends ConsumerStatefulWidget {
  const PrintKitScreen({super.key});

  @override
  ConsumerState<PrintKitScreen> createState() => _PrintKitScreenState();
}

class _PrintKitScreenState extends ConsumerState<PrintKitScreen> {
  final _ipCtrl = TextEditingController(text: '');
  final _portCtrl = TextEditingController(text: '9100');
  int _cols = 48; // 48 = 80mm, 32 = 58mm
  bool _kickDrawer = false;
  ProductItem? _selectedProduct;
  String _template = 'barcode'; // 'barcode' | 'upi_standee' | 'promo_poster'
  ProductLabelStyle _labelStyle = ProductLabelStyle.classic;
  int _copies = 1;
  bool _sending = false;
  bool _loadedCfg = false;

  @override
  void dispose() {
    _ipCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrinterCfg() async {
    if (_loadedCfg) return;
    _loadedCfg = true;
    final cfg = await ref.read(khataDbProvider).getPrinterConfig();
    if (!mounted) return;
    setState(() {
      _ipCtrl.text = cfg.ip;
      _portCtrl.text = '${cfg.port}';
      _cols = cfg.cols;
      _kickDrawer = cfg.kickDrawer;
    });
  }

  @override
  Widget build(BuildContext context) {
    _loadPrinterCfg();
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final product =
        _selectedProduct ?? (products.isNotEmpty ? products.first : null);
    final db = ref.watch(khataDbProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.printKit)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: KhataColors.brandIndigo.withOpacity(0.08),
            child: ListTile(
              onTap: () => context.push('/invoice-templates'),
              leading: const CircleAvatar(
                backgroundColor: KhataColors.brandIndigo,
                child: Icon(Icons.palette_outlined, color: Colors.white),
              ),
              title: Text(
                s.isHi
                    ? 'इनवॉइस टेम्पलेट स्टूडियो (30 डिज़ाइन)'
                    : 'Invoice Templates (7 Layouts × 30 Looks)',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                s.isHi
                    ? 'A4, Tally, Banner, 80mm/58mm और सभी कलर थीम चुनें'
                    : 'Customize bill A4/Thermal receipt looks & live PDF',
              ),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            s.isHi ? 'प्रिंटकिट टेम्पलेट चुनें' : 'PrintKit Studio Template',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'barcode', label: Text('Price/Barcode')),
              ButtonSegment(value: 'upi_standee', label: Text('UPI Standee')),
              ButtonSegment(value: 'promo_poster', label: Text('Promo Poster')),
            ],
            selected: {_template},
            onSelectionChanged: (v) => setState(() => _template = v.first),
          ),
          const SizedBox(height: 12),

          if (_template == 'barcode' && products.isNotEmpty) ...[
            DropdownButtonFormField<String>(
              value: product?.id,
              decoration: InputDecoration(
                labelText: s.isHi ? 'प्रोडक्ट चुनें' : 'Select Product',
              ),
              items: [
                for (final p in products)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text('${p.name} ($symbol${p.sellPrice})'),
                  ),
              ],
              onChanged: (id) {
                setState(
                  () =>
                      _selectedProduct = products.firstWhere((e) => e.id == id),
                );
              },
            ),
            const SizedBox(height: 12),
          ],
          if (_template == 'barcode') ...[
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
                    selected: _labelStyle == st,
                    onSelected: (_) => setState(() => _labelStyle = st),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
          ],

          // Live Preview Card
          Center(
            child: Container(
              width: 290,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KhataColors.brandNavy, width: 1.5),
              ),
              child: _buildTemplatePreview(biz, symbol, product, db),
            ),
          ),
          const SizedBox(height: 12),

          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (_template == 'barcode') ...[
                Text('${s.isHi ? 'प्रतियाँ' : 'Copies'}: $_copies'),
                IconButton(
                  onPressed: () =>
                      setState(() => _copies = (_copies - 1).clamp(1, 50)),
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                IconButton(
                  onPressed: () =>
                      setState(() => _copies = (_copies + 1).clamp(1, 50)),
                  icon: const Icon(Icons.add_circle_outline),
                ),
                const SizedBox(width: 8),
              ],
              FilledButton.icon(
                onPressed: () =>
                    _printCurrentTemplatePdf(biz, symbol, product, db),
                icon: const Icon(Icons.print),
                label: Text(
                  s.isHi ? 'PDF प्रिंट / सेव करें' : 'Print / Save PDF',
                ),
              ),
            ],
          ),

          const Divider(height: 32),

          // Thermal Hardware Config (saved to SQLite)
          Text(
            s.isHi
                ? 'थर्मल प्रिंटर सेटअप (Wi-Fi / LAN पोर्ट 9100)'
                : 'Thermal Printer Setup (Wi-Fi / LAN)',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _ipCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Printer IP (leave blank for PDF)',
                    hintText: '192.168.1.100',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _portCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Port'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              ChoiceChip(
                label: const Text('58mm (32 cols)'),
                selected: _cols == 32,
                onSelected: (_) => setState(() => _cols = 32),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('80mm (48 cols)'),
                selected: _cols == 48,
                onSelected: (_) => setState(() => _cols = 48),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Kick Cash Drawer on Bill Print'),
            value: _kickDrawer,
            onChanged: (v) => setState(() => _kickDrawer = v),
          ),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: () async {
                    await db.savePrinterConfig(
                      ip: _ipCtrl.text,
                      port: int.tryParse(_portCtrl.text) ?? 9100,
                      cols: _cols,
                      kickDrawer: _kickDrawer,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Printer settings saved!'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.save),
                  label: const Text('Save Printer'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _sending ? null : _sendLanTestPrint,
                  icon: const Icon(Icons.receipt),
                  label: Text(_sending ? 'Sending...' : 'Test Print'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTemplatePreview(
    BusinessProfile? biz,
    String symbol,
    ProductItem? product,
    KhataOfflineDb db,
  ) {
    final shopName = biz?.name ?? 'KhataOne';
    if (_template == 'upi_standee') {
      final upi = biz?.upiId.isNotEmpty == true ? biz!.upiId : 'shop@upi';
      final uri = db.native.buildUpiQr(upi, shopName, 0.0, 'PAY');
      return Column(
        children: [
          Text(
            shopName,
            style: const TextStyle(
              color: KhataColors.brandNavy,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'SCAN & PAY VIA ANY UPI APP',
            style: TextStyle(
              color: KhataColors.emerald,
              fontWeight: FontWeight.w800,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 8),
          QrImageView(data: uri, size: 130, backgroundColor: Colors.white),
          const SizedBox(height: 6),
          Text(
            upi,
            style: const TextStyle(
              color: Colors.black87,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );
    }
    if (_template == 'promo_poster') {
      return Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: KhataColors.accentCoral,
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'SPECIAL STORE OFFER',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            shopName,
            style: const TextStyle(
              color: KhataColors.brandNavy,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Fresh Arrivals & Great Prices Every Day!',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black87, fontSize: 13),
          ),
          if (biz?.phone.isNotEmpty == true) ...[
            const SizedBox(height: 8),
            Text(
              'Call / WhatsApp: ${biz!.phone}',
              style: const TextStyle(color: Colors.black54, fontSize: 11),
            ),
          ],
        ],
      );
    }
    if (product == null) {
      return const Text(
        'Add a product first to preview label.',
        style: TextStyle(color: Colors.black54),
      );
    }
    final bg = _labelStyle == ProductLabelStyle.kraft
        ? const Color(0xFFF6EFE6)
        : (_labelStyle == ProductLabelStyle.botanical
              ? const Color(0xFFECF5F0)
              : (_labelStyle == ProductLabelStyle.bold
                    ? const Color(0xFFFFF5F5)
                    : Colors.transparent));
    final accent = _labelStyle == ProductLabelStyle.botanical
        ? const Color(0xFF235347)
        : (_labelStyle == ProductLabelStyle.kraft
              ? const Color(0xFF5C4033)
              : Colors.black);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(
          _labelStyle == ProductLabelStyle.sticker ? 16 : 6,
        ),
        border: Border.all(
          color: accent,
          width: _labelStyle == ProductLabelStyle.bold ? 2.2 : 1.0,
        ),
      ),
      child: Column(
        children: [
          Text(
            shopName,
            style: TextStyle(
              color: accent.withOpacity(0.75),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            product.name,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: accent,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (_labelStyle == ProductLabelStyle.pharma &&
              product.expiryDate.isNotEmpty)
            Text(
              'EXP: ${product.expiryDate}',
              style: const TextStyle(fontSize: 10, color: Colors.red),
            ),
          if (_labelStyle == ProductLabelStyle.wholesale &&
              product.packSize > 1)
            Text(
              'Pack: ${product.packSize.toStringAsFixed(0)} ${product.unit}',
              style: const TextStyle(fontSize: 10, color: Colors.black54),
            ),
          const SizedBox(height: 8),
          QrImageView(
            data: product.barcode.isNotEmpty ? product.barcode : product.sku,
            size: 92,
            backgroundColor: Colors.white,
          ),
          Text(
            product.barcode.isNotEmpty ? product.barcode : product.sku,
            style: TextStyle(color: accent, fontSize: 11, letterSpacing: 1.2),
          ),
          const SizedBox(height: 6),
          Text(
            'MRP $symbol${product.sellPrice.toStringAsFixed(2)}',
            style: TextStyle(
              color: accent,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _printCurrentTemplatePdf(
    BusinessProfile? biz,
    String symbol,
    ProductItem? p,
    KhataOfflineDb db,
  ) async {
    final doc = pw.Document();
    final shopName = biz?.name ?? 'KhataOne';
    if (_template == 'barcode' && p != null) {
      for (int i = 0; i < _copies; i++) {
        doc.addPage(
          pw.Page(
            pageFormat: const PdfPageFormat(
              50 * PdfPageFormat.mm,
              30 * PdfPageFormat.mm,
              marginAll: 2 * PdfPageFormat.mm,
            ),
            build: (_) => pw.Center(
              child: pw.Column(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.Text(shopName, style: const pw.TextStyle(fontSize: 7)),
                  pw.Text(
                    p.name,
                    style: pw.TextStyle(
                      fontSize: 9,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 2),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: p.barcode.isNotEmpty
                        ? p.barcode
                        : p.id.substring(0, 8),
                    width: 40 * PdfPageFormat.mm,
                    height: 10 * PdfPageFormat.mm,
                  ),
                  pw.Text(
                    '$symbol${p.sellPrice.toStringAsFixed(2)}',
                    style: pw.TextStyle(
                      fontSize: 11,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }
    } else {
      final upi = biz?.upiId.isNotEmpty == true ? biz!.upiId : 'shop@upi';
      final uri = db.native.buildUpiQr(upi, shopName, 0.0, 'PAY');
      doc.addPage(
        pw.Page(
          build: (_) => pw.Center(
            child: pw.Column(
              mainAxisAlignment: pw.MainAxisAlignment.center,
              children: [
                pw.Text(
                  shopName,
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 12),
                if (_template == 'upi_standee') ...[
                  pw.Text('SCAN & PAY VIA UPI'),
                  pw.SizedBox(height: 12),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: uri,
                    width: 160,
                    height: 160,
                  ),
                  pw.SizedBox(height: 10),
                  pw.Text(upi),
                ] else ...[
                  pw.Text(
                    'SPECIAL STORE OFFER',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 8),
                  pw.Text('Visit us for fresh stock and best prices!'),
                ],
              ],
            ),
          ),
        ),
      );
    }
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }

  Future<void> _sendLanTestPrint() async {
    final ip = _ipCtrl.text.trim();
    if (ip.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter printer IP first.')));
      return;
    }
    setState(() => _sending = true);
    try {
      final socket = await Socket.connect(
        ip,
        int.tryParse(_portCtrl.text.trim()) ?? 9100,
        timeout: const Duration(seconds: 3),
      );
      final bizName =
          ref.read(businessProvider).valueOrNull?.name ?? 'KhataOne';
      socket.add([0x1B, 0x40, 0x1B, 0x61, 0x01]);
      socket.write('$bizName\nKhataOne ESC/POS Test OK ($_cols cols)\n\n\n');
      socket.add([0x1D, 0x56, 0x41, 0x03]);
      await socket.flush();
      await socket.close();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Test print sent!')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Printer connection failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }
}
