import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Offline PDF generator & thermal payload builder for Batch Price, Barcode & QR Labels.
class PrintLabelsPdfBuilder {
  /// Returns scannable code for a product (barcode -> sku -> deterministic 890* code).
  static String codeForProduct(ProductItem item) {
    if (item.barcode.trim().isNotEmpty) return item.barcode.trim();
    if (item.sku.trim().isNotEmpty) return item.sku.trim();
    var h = 0;
    for (final c in item.id.codeUnits) {
      h = (h * 31 + c) & 0x7FFFFFFF;
    }
    final digits = h.toString().padLeft(10, '0').substring(0, 10);
    return '890$digits';
  }

  /// Generates multi-page A4 sheet or continuous 58mm / 80mm / 50x30 / 38x25 label PDF bytes.
  static Future<Uint8List> buildBatchLabelsPdf({
    required BusinessProfile? biz,
    required List<ProductItem> labels,
    required ProductLabelStyle style,
    required String sheetLayout, // thermal_58mm | thermal_80mm | roll_50x30 | roll_38x25 | a4_24 | a4_40
    required String labelMode, // barcode | qr | both
    bool showShopName = true,
    bool showPrice = true,
    bool showMrp = true,
    bool showCodeText = true,
  }) async {
    final doc = pw.Document();
    final shopName = biz?.name ?? 'KhataOne';
    final pdfSymbol = (biz == null || biz.currencySymbol == '₹')
        ? 'Rs.'
        : biz.currencyCode;

    final wantBarcode = labelMode == 'barcode' || labelMode == 'both';
    final wantQr = labelMode == 'qr' || labelMode == 'both';

    pw.Widget buildLabelBox(ProductItem item, double fontScale, double maxW) {
      final code = codeForProduct(item);
      final labelName = item.name.length > 34
          ? '${item.name.substring(0, 32)}..'
          : item.name;
      final isMinimal = style == ProductLabelStyle.minimal;
      final isBold = style == ProductLabelStyle.bold;
      final isSticker = style == ProductLabelStyle.sticker;
      final isKraft = style == ProductLabelStyle.kraft;

      final borderColor = isKraft
          ? PdfColor.fromInt(0xFF8C6239)
          : (style == ProductLabelStyle.botanical
                ? PdfColor.fromInt(0xFF2E6F40)
                : PdfColors.black);
      final bgColor = isKraft ? PdfColor.fromInt(0xFFFAF3EA) : PdfColors.white;

      final qrPayload =
          '${item.name}|$pdfSymbol${item.sellPrice.toStringAsFixed(0)}|$code';

      return pw.Container(
        padding: pw.EdgeInsets.all(3.5 * fontScale),
        decoration: pw.BoxDecoration(
          color: bgColor,
          border: isMinimal
              ? pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey400, width: 0.6),
                )
              : pw.Border.all(color: borderColor, width: isBold ? 1.5 : 0.7),
          borderRadius: isSticker
              ? const pw.BorderRadius.all(pw.Radius.circular(6))
              : null,
        ),
        child: pw.Column(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            if (showShopName)
              pw.Text(
                shopName,
                maxLines: 1,
                style: pw.TextStyle(
                  fontSize: 6.2 * fontScale,
                  color: PdfColors.grey700,
                ),
              ),
            pw.Text(
              labelName,
              maxLines: 1,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(
                fontSize: 8 * fontScale,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            if (showPrice || showMrp) ...[
              pw.SizedBox(height: 1.5),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  if (showPrice)
                    pw.Text(
                      '$pdfSymbol${item.sellPrice.toStringAsFixed(item.sellPrice % 1 == 0 ? 0 : 2)}',
                      style: pw.TextStyle(
                        fontSize: 9.5 * fontScale,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  if (showMrp && item.mrp > item.sellPrice) ...[
                    pw.SizedBox(width: 4),
                    pw.Text(
                      'MRP $pdfSymbol${item.mrp.toStringAsFixed(0)}',
                      style: pw.TextStyle(
                        fontSize: 6.8 * fontScale,
                        color: PdfColors.grey700,
                        decoration: pw.TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            if (labelMode == 'both') ...[
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.code128(),
                    data: code,
                    drawText: showCodeText,
                    width: (maxW * 0.56).clamp(24.0, 120.0),
                    height: 7.5 * PdfPageFormat.mm * fontScale,
                    textStyle: pw.TextStyle(fontSize: 5.5 * fontScale),
                  ),
                  pw.SizedBox(width: 4),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrPayload,
                    width: 10 * PdfPageFormat.mm * fontScale,
                    height: 10 * PdfPageFormat.mm * fontScale,
                  ),
                ],
              ),
            ] else if (wantQr) ...[
              pw.SizedBox(height: 2),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.center,
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrPayload,
                    width: 12 * PdfPageFormat.mm * fontScale,
                    height: 12 * PdfPageFormat.mm * fontScale,
                  ),
                  if (showCodeText) ...[
                    pw.SizedBox(width: 5),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          code,
                          style: pw.TextStyle(
                            fontSize: 6.5 * fontScale,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (item.unit.isNotEmpty)
                          pw.Text(
                            'Unit: ${item.unit}',
                            style: pw.TextStyle(
                              fontSize: 5.8 * fontScale,
                              color: PdfColors.grey700,
                            ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ] else if (wantBarcode) ...[
              pw.SizedBox(height: 2),
              pw.BarcodeWidget(
                barcode: pw.Barcode.code128(),
                data: code,
                drawText: showCodeText,
                width: (maxW * 0.78).clamp(28.0, 140.0),
                height: 8.5 * PdfPageFormat.mm * fontScale,
                textStyle: pw.TextStyle(fontSize: 6 * fontScale),
              ),
            ],
            if (style == ProductLabelStyle.pharma && item.expiryDate.isNotEmpty)
              pw.Text(
                'EXP: ${item.expiryDate}',
                style: pw.TextStyle(
                  fontSize: 5.8 * fontScale,
                  color: PdfColors.grey700,
                ),
              ),
            if (style == ProductLabelStyle.wholesale &&
                item.packSize > 1 &&
                item.packUnit.isNotEmpty)
              pw.Text(
                '1 ${item.packUnit} = ${item.packSize.toStringAsFixed(0)} ${item.unit}',
                style: pw.TextStyle(
                  fontSize: 5.8 * fontScale,
                  color: PdfColors.grey700,
                ),
              ),
          ],
        ),
      );
    }

    if (sheetLayout == 'thermal_58mm' ||
        sheetLayout == 'thermal_80mm' ||
        sheetLayout == 'roll_50x30' ||
        sheetLayout == 'roll_38x25') {
      final (double wMm, double hMm, double scale) = switch (sheetLayout) {
        'thermal_58mm' => (58.0, 38.0, 1.0),
        'thermal_80mm' => (80.0, 44.0, 1.15),
        'roll_38x25' => (38.0, 25.0, 0.76),
        _ => (50.0, 30.0, 0.92),
      };
      final wPt = (wMm - 3.0) * PdfPageFormat.mm;
      for (final item in labels) {
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat(
              wMm * PdfPageFormat.mm,
              hMm * PdfPageFormat.mm,
              marginAll: 1.5 * PdfPageFormat.mm,
            ),
            build: (_) => pw.Center(child: buildLabelBox(item, scale, wPt)),
          ),
        );
      }
      return doc.save();
    }

    final cols = sheetLayout == 'a4_40' ? 4 : 3;
    final rows = sheetLayout == 'a4_40' ? 10 : 8;
    final perPage = cols * rows;
    final cellHeight = sheetLayout == 'a4_40' ? 70.0 : 90.0;
    final fontScale = sheetLayout == 'a4_40' ? 0.80 : 0.96;
    final approxCellW = (190.0 / cols) * PdfPageFormat.mm;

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
                              approxCellW,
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
    return doc.save();
  }
}

/// Khazana-style Print Price, Barcode & QR Labels Studio (100% Free & Offline).
class PrintLabelsScreen extends ConsumerStatefulWidget {
  const PrintLabelsScreen({super.key});

  @override
  ConsumerState<PrintLabelsScreen> createState() => _PrintLabelsScreenState();
}

class _PrintLabelsScreenState extends ConsumerState<PrintLabelsScreen> {
  final Map<String, int> _qtyById = {};
  final _searchCtrl = TextEditingController();
  ProductItem? _previewProduct;
  ProductLabelStyle _style = ProductLabelStyle.classic;
  String _labelMode = 'barcode'; // barcode | qr | both
  String _sheetLayout = 'thermal_58mm'; // thermal_58mm | thermal_80mm | roll_50x30 | roll_38x25 | a4_24 | a4_40
  bool _showShopName = true;
  bool _showPrice = true;
  bool _showMrp = true;
  bool _showCodeText = true;
  bool _printing = false;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<ProductItem> _collectSelectedLabels(List<ProductItem> products) {
    final labels = <ProductItem>[];
    for (final item in products) {
      final qty = _qtyById[item.id] ?? 0;
      for (int i = 0; i < qty; i++) {
        labels.add(item);
      }
    }
    return labels;
  }

  Future<void> _printLabelsPdf(
    BusinessProfile? biz,
    List<ProductItem> products,
  ) async {
    final labels = _collectSelectedLabels(products);
    if (labels.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select at least 1 product label.')),
      );
      return;
    }
    setState(() => _printing = true);
    try {
      final bytes = await PrintLabelsPdfBuilder.buildBatchLabelsPdf(
        biz: biz,
        labels: labels,
        style: _style,
        sheetLayout: _sheetLayout,
        labelMode: _labelMode,
        showShopName: _showShopName,
        showPrice: _showPrice,
        showMrp: _showMrp,
        showCodeText: _showCodeText,
      );
      await Printing.layoutPdf(
        name: 'KhataOne_Labels_${labels.length}',
        onLayout: (_) async => bytes,
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _shareLabelsPdf(
    BusinessProfile? biz,
    List<ProductItem> products,
  ) async {
    final labels = _collectSelectedLabels(products);
    if (labels.isEmpty) return;
    setState(() => _printing = true);
    try {
      final bytes = await PrintLabelsPdfBuilder.buildBatchLabelsPdf(
        biz: biz,
        labels: labels,
        style: _style,
        sheetLayout: _sheetLayout,
        labelMode: _labelMode,
        showShopName: _showShopName,
        showPrice: _showPrice,
        showMrp: _showMrp,
        showCodeText: _showCodeText,
      );
      final dir = await getTemporaryDirectory();
      final f = File(p.join(dir.path, 'khataone_labels_${labels.length}.pdf'));
      await f.writeAsBytes(bytes);
      await Share.shareXFiles(
        [XFile(f.path)],
        text:
            '${labels.length} Price/Barcode Labels — ${biz?.name ?? 'KhataOne'}',
      );
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _printDirectThermalLan(
    BusinessProfile? biz,
    List<ProductItem> products,
  ) async {
    final labels = _collectSelectedLabels(products);
    if (labels.isEmpty) return;
    final db = ref.read(khataDbProvider);
    final cfg = await db.getPrinterConfig();
    if (cfg.ip.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Set your 58mm / 80mm LAN printer IP in Manage → Hardware, or use Print for Bluetooth/USB.',
            ),
          ),
        );
      }
      return;
    }

    setState(() => _printing = true);
    try {
      final socket = await Socket.connect(
        cfg.ip,
        cfg.port,
        timeout: const Duration(seconds: 2),
      );
      final sym = (biz == null || biz.currencySymbol == '₹')
          ? 'Rs.'
          : biz.currencyCode;
      for (final item in labels) {
        final code = PrintLabelsPdfBuilder.codeForProduct(item);
        // ESC @ initialize + center align
        socket.add([0x1B, 0x40, 0x1B, 0x61, 0x01]);
        if (_showShopName && biz != null) {
          socket.add('${biz.name}\n'.codeUnits);
        }
        // Bold product name
        socket.add([0x1B, 0x45, 0x01]);
        socket.add('${item.name}\n'.codeUnits);
        socket.add([0x1B, 0x45, 0x00]);
        if (_showPrice) {
          socket.add([0x1D, 0x21, 0x11]); // Double width & height
          socket.add('$sym${item.sellPrice.toStringAsFixed(0)}\n'.codeUnits);
          socket.add([0x1D, 0x21, 0x00]);
        }
        // Print Code-128 Barcode (GS k 73 n ...)
        if (_labelMode == 'barcode' || _labelMode == 'both') {
          final codeBytes = '{B$code'.codeUnits;
          socket.add([0x1D, 0x68, 56]); // height
          socket.add([0x1D, 0x48, _showCodeText ? 2 : 0]); // HRI below
          socket.add([0x1D, 0x6B, 73, codeBytes.length, ...codeBytes]);
        } else if (_showCodeText) {
          socket.add('$code\n'.codeUnits);
        }
        socket.add('\n----------------\n\n'.codeUnits);
      }
      await socket.flush();
      await socket.close();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Sent ${labels.length} label(s) to ${cfg.ip}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Thermal printer unreachable: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  Future<void> _loadFromDeliveryPo(List<ProductItem> products) async {
    final pos = ref.read(purchaseOrdersProvider).valueOrNull ?? [];
    if (pos.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No Purchase Orders yet. Use "Match Stock" or pick products below.',
          ),
        ),
      );
      return;
    }

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        children: [
          const Text(
            'Batch Print Delivery / PO',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Tap a delivery order to queue labels for every received item.',
            style: TextStyle(fontSize: 13, color: KhataColors.mutedSlate),
          ),
          const SizedBox(height: 12),
          for (final po in pos)
            Card(
              child: ListTile(
                onTap: () {
                  setState(() {
                    for (final item in po.items) {
                      final match = products.where(
                        (p) => p.id == item.productId || p.name == item.name,
                      );
                      final target = match.firstOrNull;
                      if (target != null) {
                        final copies = item.qty.round().clamp(1, 200);
                        _qtyById[target.id] =
                            (_qtyById[target.id] ?? 0) + copies;
                        _previewProduct ??= target;
                      }
                    }
                  });
                  Navigator.pop(ctx);
                },
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFEBEDFC),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    color: KhataColors.brandIndigo,
                  ),
                ),
                title: Text(
                  '${po.poNumber} • ${po.supplierName}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${po.items.length} items • ${DateFormat('dd MMM yyyy').format(DateTime.fromMillisecondsSinceEpoch(po.createdAt))}',
                ),
                trailing: const Icon(Icons.chevron_right),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _editCopiesDialog(ProductItem item) async {
    final ctrl = TextEditingController(text: '${_qtyById[item.id] ?? 1}');
    final res = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Copies for ${item.name}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Number of labels',
            hintText: 'e.g. 12',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final n = int.tryParse(ctrl.text.trim()) ?? 0;
              Navigator.pop(ctx, n.clamp(0, 500));
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (res != null) {
      setState(() {
        if (res <= 0) {
          _qtyById.remove(item.id);
        } else {
          _qtyById[item.id] = res;
          _previewProduct = item;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final totalLabels = _qtyById.values.fold<int>(0, (a, b) => a + b);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? products
        : products
              .where(
                (p) =>
                    p.name.toLowerCase().contains(query) ||
                    p.barcode.toLowerCase().contains(query) ||
                    p.sku.toLowerCase().contains(query),
              )
              .toList();

    final sampleProd =
        _previewProduct ??
        (filtered.isNotEmpty
            ? filtered.first
            : const ProductItem(
                id: 'demo_cooktop',
                businessId: 'local',
                name: 'Induction cooktop',
                sellPrice: 20,
                mrp: 25,
                barcode: '8901234567890',
              ));

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'प्राइस व बारकोड लेबल्स' : 'Print labels',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: 'Send directly to 58mm/80mm LAN Printer',
            onPressed: (_printing || totalLabels == 0)
                ? null
                : () => _printDirectThermalLan(biz, products),
            icon: const Icon(Icons.router_outlined),
          ),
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
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
          decoration: BoxDecoration(
            color: isDark ? KhataColors.darkCard : Colors.white,
            border: Border(
              top: BorderSide(
                color: isDark
                    ? KhataColors.darkBorder
                    : KhataColors.lightBorder,
              ),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: (_printing || totalLabels == 0)
                      ? null
                      : () => _shareLabelsPdf(biz, products),
                  icon: const Icon(Icons.share_outlined, size: 18),
                  label: Text(
                    s.isHi ? 'PDF शेयर' : 'Share PDF',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                    minimumSize: const Size(0, 48),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: (_printing || totalLabels == 0)
                      ? null
                      : () => _printLabelsPdf(biz, products),
                  icon: const Icon(Icons.print_outlined, size: 19),
                  label: Text(
                    _printing
                        ? 'Building PDF...'
                        : 'Print $totalLabels Label${totalLabels == 1 ? '' : 's'}',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        children: [
          // Khazana Indigo Hero Card with Live Label Preview
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF3E48C6), Color(0xFF5A65E8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Text(
                        'FREE • NO LIMITS',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      _sheetLayout == 'thermal_58mm'
                          ? '58 mm'
                          : (_sheetLayout == 'thermal_80mm'
                                ? '80 mm'
                                : _sheetLayout.toUpperCase().replaceAll(
                                    '_',
                                    ' ',
                                  )),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.88),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Print price & barcode labels',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Barcode labels • QR & price tags • Batch printing • 58mm & 80mm printers',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.88),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 14),
                _LiveLabelPreviewCard(
                  biz: biz,
                  item: sampleProd,
                  style: _style,
                  labelMode: _labelMode,
                  showShopName: _showShopName,
                  showPrice: _showPrice,
                  showMrp: _showMrp,
                  showCodeText: _showCodeText,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Label Mode Segmented Pill (Barcode | QR + Price | Both)
          Text(
            s.isHi ? 'लेबल प्रकार (Label Type)' : 'Label Type',
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(
                value: 'barcode',
                icon: Icon(Icons.barcode_reader, size: 17),
                label: Text('Barcode'),
              ),
              ButtonSegment(
                value: 'qr',
                icon: Icon(Icons.qr_code_2_rounded, size: 17),
                label: Text('QR & Price'),
              ),
              ButtonSegment(
                value: 'both',
                icon: Icon(Icons.view_week_outlined, size: 17),
                label: Text('Both'),
              ),
            ],
            selected: {_labelMode},
            onSelectionChanged: (v) => setState(() => _labelMode = v.first),
          ),
          const SizedBox(height: 12),

          // Printer / Sheet Selector (58mm, 80mm, 50x30, 38x25, A4 24, A4 40)
          DropdownButtonFormField<String>(
            value: _sheetLayout,
            decoration: const InputDecoration(
              labelText: 'Your Label Printer / Sheet Size',
            ),
            items: const [
              DropdownMenuItem(
                value: 'thermal_58mm',
                child: Text('Thermal Label Printer — 58 mm Roll'),
              ),
              DropdownMenuItem(
                value: 'thermal_80mm',
                child: Text('Thermal Label Printer — 80 mm Roll'),
              ),
              DropdownMenuItem(
                value: 'roll_50x30',
                child: Text('Sticker Roll — 50 × 30 mm'),
              ),
              DropdownMenuItem(
                value: 'roll_38x25',
                child: Text('Sticker Roll — 38 × 25 mm'),
              ),
              DropdownMenuItem(
                value: 'a4_24',
                child: Text('A4 Sheet — 24 labels (3 × 8)'),
              ),
              DropdownMenuItem(
                value: 'a4_40',
                child: Text('A4 Sheet — 40 labels (4 × 10)'),
              ),
            ],
            onChanged: (v) =>
                setState(() => _sheetLayout = v ?? 'thermal_58mm'),
          ),
          const SizedBox(height: 10),

          // 8 Product Label Styles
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

          // Field Toggles
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              FilterChip(
                label: const Text('Shop Name'),
                selected: _showShopName,
                onSelected: (v) => setState(() => _showShopName = v),
              ),
              FilterChip(
                label: const Text('Sale Price'),
                selected: _showPrice,
                onSelected: (v) => setState(() => _showPrice = v),
              ),
              FilterChip(
                label: const Text('MRP'),
                selected: _showMrp,
                onSelected: (v) => setState(() => _showMrp = v),
              ),
              FilterChip(
                label: const Text('Code Digits'),
                selected: _showCodeText,
                onSelected: (v) => setState(() => _showCodeText = v),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Batch Delivery Quick Actions
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _loadFromDeliveryPo(products),
                  icon: const Icon(Icons.local_shipping_outlined, size: 17),
                  label: const Text('From Delivery (PO)'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: products.isEmpty
                      ? null
                      : () {
                          setState(() {
                            for (final p in products) {
                              if (p.stockQty > 0) {
                                _qtyById[p.id] = p.stockQty.round().clamp(
                                  1,
                                  100,
                                );
                              }
                            }
                          });
                        },
                  icon: const Icon(Icons.inventory_outlined, size: 17),
                  label: const Text('Match Stock Qty'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Search Box
          TextField(
            controller: _searchCtrl,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: s.isHi
                  ? 'प्रोडक्ट या बारकोड खोजें'
                  : 'Search products, barcode or SKU',
              suffixIcon: _searchCtrl.text.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(() => _searchCtrl.clear()),
                      icon: const Icon(Icons.close),
                    ),
            ),
          ),
          const SizedBox(height: 12),

          Text(
            '${s.isHi ? 'प्रोडक्ट और कॉपी चुनें' : 'Pick Products & Label Copies'} (${filtered.length})',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),

          if (filtered.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text('No matching products found.'),
              ),
            )
          else
            for (final item in filtered) ...[
              Card(
                child: ListTile(
                  onTap: () => setState(() => _previewProduct = item),
                  title: Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '$symbol${item.sellPrice.toStringAsFixed(0)}${item.mrp > item.sellPrice ? ' (MRP $symbol${item.mrp.toStringAsFixed(0)})' : ''} • ${PrintLabelsPdfBuilder.codeForProduct(item)}',
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: () {
                          final cur = _qtyById[item.id] ?? 0;
                          setState(() {
                            if (cur <= 1) {
                              _qtyById.remove(item.id);
                            } else {
                              _qtyById[item.id] = cur - 1;
                            }
                          });
                        },
                      ),
                      InkWell(
                        onTap: () => _editCopiesDialog(item),
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: (_qtyById[item.id] ?? 0) > 0
                                ? KhataColors.softIndigo(isDark)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '${_qtyById[item.id] ?? 0}',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                              color: (_qtyById[item.id] ?? 0) > 0
                                  ? KhataColors.brandIndigo
                                  : null,
                            ),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: KhataColors.brandIndigo,
                        ),
                        onPressed: () {
                          final cur = _qtyById[item.id] ?? 0;
                          setState(() {
                            _qtyById[item.id] = cur + 1;
                            _previewProduct = item;
                          });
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

class _LiveLabelPreviewCard extends StatelessWidget {
  final BusinessProfile? biz;
  final ProductItem item;
  final ProductLabelStyle style;
  final String labelMode;
  final bool showShopName;
  final bool showPrice;
  final bool showMrp;
  final bool showCodeText;

  const _LiveLabelPreviewCard({
    required this.biz,
    required this.item,
    required this.style,
    required this.labelMode,
    required this.showShopName,
    required this.showPrice,
    required this.showMrp,
    required this.showCodeText,
  });

  @override
  Widget build(BuildContext context) {
    final code = PrintLabelsPdfBuilder.codeForProduct(item);
    final sym = biz?.currencySymbol ?? '₹';
    final isKraft = style == ProductLabelStyle.kraft;
    final cardBg = isKraft ? const Color(0xFFFAF3EA) : Colors.white;
    final qrPayload =
        '${item.name}|$sym${item.sellPrice.toStringAsFixed(0)}|$code';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(
          style == ProductLabelStyle.sticker ? 20 : 14,
        ),
        border: style == ProductLabelStyle.bold
            ? Border.all(color: Colors.black, width: 2)
            : (isKraft
                  ? Border.all(color: const Color(0xFF9C6B3D), width: 1.2)
                  : null),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.14),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Color(0xFF151923)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (showShopName && biz != null)
              Text(
                biz!.name,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF6B7280),
                ),
              ),
            Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            if (showPrice || (showMrp && item.mrp > item.sellPrice)) ...[
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  if (showPrice)
                    Text(
                      '$sym${item.sellPrice.toStringAsFixed(item.sellPrice % 1 == 0 ? 0 : 2)}',
                      style: const TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  if (showMrp && item.mrp > item.sellPrice) ...[
                    const SizedBox(width: 8),
                    Text(
                      'MRP $sym${item.mrp.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF6B7280),
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (labelMode == 'barcode' || labelMode == 'both')
                  Expanded(
                    child: Column(
                      children: [
                        SizedBox(
                          height: 44,
                          child: CustomPaint(
                            size: const Size(double.infinity, 44),
                            painter: _FakeBarcodePainter(code),
                          ),
                        ),
                        if (showCodeText) ...[
                          const SizedBox(height: 4),
                          Text(
                            code.split('').join(' '),
                            style: const TextStyle(
                              fontSize: 11.5,
                              letterSpacing: 1.2,
                              color: Color(0xFF374151),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (labelMode == 'both') const SizedBox(width: 12),
                if (labelMode == 'qr' || labelMode == 'both')
                  QrImageView(
                    data: qrPayload,
                    size: labelMode == 'qr' ? 78 : 58,
                    padding: EdgeInsets.zero,
                  ),
              ],
            ),
            if (labelMode == 'qr' && showCodeText) ...[
              const SizedBox(height: 4),
              Center(
                child: Text(
                  code,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                    color: Color(0xFF374151),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FakeBarcodePainter extends CustomPainter {
  final String seed;
  _FakeBarcodePainter(this.seed);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = const Color(0xFF111827);
    final bars = <double>[];
    final units = seed.isEmpty ? '8901234567890'.codeUnits : seed.codeUnits;
    for (int i = 0; i < 42; i++) {
      final c = units[i % units.length];
      bars.add(1.2 + ((c + i * 7) % 3) * 1.1);
    }
    final totalUnits = bars.fold<double>(0, (a, b) => a + b + 1.8);
    final unitW = (size.width * 0.86) / totalUnits;
    var x = size.width * 0.07;
    for (int i = 0; i < bars.length; i++) {
      final w = bars[i] * unitW;
      canvas.drawRect(Rect.fromLTWH(x, 0, w, size.height), paint);
      x += w + (1.8 + (i % 2) * 0.6) * unitW;
    }
  }

  @override
  bool shouldRepaint(covariant _FakeBarcodePainter oldDelegate) =>
      oldDelegate.seed != seed;
}
