import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart' show Color;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../bridge/khataone_engine.dart';
import '../catalog/invoice_templates.dart';
import '../models/models.dart';

PdfColor _toPdfColor(Color c) => PdfColor.fromInt(c.toARGB32());

String _pdfSymbol(BusinessProfile biz) =>
    biz.currencySymbol == '₹' ? 'Rs.' : biz.currencyCode;

String _docHeading(BusinessProfile biz, InvoiceRecord inv) {
  switch (inv.docType) {
    case 'estimate':
      return 'ESTIMATE / QUOTATION';
    case 'proforma':
      return 'PROFORMA INVOICE';
    case 'sale_order':
      return 'SALE ORDER';
    case 'challan':
      return 'DELIVERY CHALLAN';
    case 'return':
      return 'CREDIT NOTE / RETURN';
    default:
      if (biz.taxMode == TaxMode.none) return 'BILL OF SUPPLY';
      if (biz.taxMode == TaxMode.saudiZatca) return 'TAX INVOICE (FATOORA)';
      return 'TAX INVOICE';
  }
}

InvoiceRecord buildSamplePreviewInvoice(BusinessProfile biz) {
  return InvoiceRecord(
    id: 'sample-preview',
    businessId: biz.id,
    docType: 'invoice',
    billNo: 'INV-0042',
    partyName: 'Walk-in Customer',
    subtotal: 684.75,
    discountTotal: 25.00,
    taxTotal: 65.25,
    roundOff: 0.00,
    grandTotal: 725.00,
    paidAmount: 725.00,
    dueAmount: 0.00,
    status: 'paid',
    paymentModes: 'upi',
    createdAt: DateTime.now().millisecondsSinceEpoch,
    items: const [
      InvoiceLineRecord(
        name: 'Basmati Rice (Premium)',
        hsnCode: '1006',
        unit: 'kg',
        qty: 2,
        unitPrice: 140,
        taxRate: 5,
        cgst: 6.67,
        sgst: 6.66,
        lineTotal: 280,
      ),
      InvoiceLineRecord(
        name: 'Masala Tea 250g',
        hsnCode: '0902',
        unit: 'pack',
        qty: 3,
        unitPrice: 120,
        taxRate: 5,
        cgst: 8.57,
        sgst: 8.57,
        lineTotal: 360,
      ),
      InvoiceLineRecord(
        name: 'Pure Cow Ghee 200ml',
        hsnCode: '0405',
        unit: 'btl',
        qty: 1,
        unitPrice: 110,
        taxRate: 12,
        cgst: 5.89,
        sgst: 5.89,
        lineTotal: 110,
      ),
    ],
  );
}

class InvoicePdfBuilder {
  static pw.MemoryImage? _tryLoadLogo(BusinessProfile biz) {
    if (biz.logoPath.isEmpty) return null;
    try {
      final f = File(biz.logoPath);
      if (!f.existsSync()) return null;
      return pw.MemoryImage(f.readAsBytesSync());
    } catch (_) {
      return null;
    }
  }

  static Future<Uint8List> buildPdf({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    required InvoiceTemplateConfig cfg,
    InvoiceExtraMeta extraMeta = const InvoiceExtraMeta(),
  }) async {
    final doc = pw.Document();
    final look = cfg.look;
    final sym = _pdfSymbol(biz);
    final dtMs = extraMeta.invoiceDateMs ?? inv.createdAt;
    final dtStr = DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(dtMs));
    final logoImage = _tryLoadLogo(biz);

    if (cfg.isThermalPaper) {
      final is58 =
          cfg.paperSize == '58mm' ||
          cfg.layout == InvoiceLayoutStyle.thermal58mm;
      final pageWidth = (is58 ? 58.0 : 80.0) * PdfPageFormat.mm;
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(
            pageWidth,
            double.infinity,
            marginAll: is58 ? 3 * PdfPageFormat.mm : 4 * PdfPageFormat.mm,
          ),
          build: (_) => _buildThermalBody(
            biz,
            inv,
            cfg,
            sym,
            dtStr,
            is58,
            logoImage,
            extraMeta,
          ),
        ),
      );
      return doc.save();
    }

    final isA5 = cfg.paperSize == 'a5';
    final pageFormat = isA5 ? PdfPageFormat.a5 : PdfPageFormat.a4;

    doc.addPage(
      pw.MultiPage(
        pageFormat: pageFormat,
        margin: pw.EdgeInsets.all(isA5 ? 16 : 24),
        build: (_) => _buildA4Body(
          biz,
          inv,
          cfg,
          look,
          sym,
          dtStr,
          isA5,
          logoImage,
          extraMeta,
        ),
      ),
    );
    return doc.save();
  }

  static Future<void> printOrSave({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    required InvoiceTemplateConfig cfg,
    InvoiceExtraMeta extraMeta = const InvoiceExtraMeta(),
  }) async {
    await Printing.layoutPdf(
      name: '${inv.billNo}_${biz.name}',
      onLayout: (_) =>
          buildPdf(biz: biz, inv: inv, cfg: cfg, extraMeta: extraMeta),
    );
  }

  /// Generates a 100% offline A5 Shipping & Parcel Kit Packing Slip PDF.
  static Future<Uint8List> buildParcelKitPdf({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    PartyAccount? party,
    String note = '',
  }) async {
    final doc = pw.Document();
    final sym = _pdfSymbol(biz);
    final dtStr = DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt));
    final totalQty = inv.items.fold(0.0, (s, e) => s + e.qty);
    final qtyLabel = totalQty % 1 == 0
        ? totalQty.toInt().toString()
        : totalQty.toStringAsFixed(1);

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(18),
        build: (_) => pw.Container(
          padding: const pw.EdgeInsets.all(14),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.black, width: 1.5),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'PARCEL PACKING SLIP',
                        style: pw.TextStyle(
                          fontSize: 13,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Bill No: ${inv.billNo} • $dtStr',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Container(
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: pw.BoxDecoration(
                      color: inv.dueAmount > 0
                          ? PdfColors.black
                          : PdfColors.grey200,
                      borderRadius: pw.BorderRadius.circular(4),
                    ),
                    child: pw.Text(
                      inv.dueAmount > 0
                          ? 'COD $sym${inv.dueAmount.toStringAsFixed(2)}'
                          : 'PREPAID',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: inv.dueAmount > 0
                            ? PdfColors.white
                            : PdfColors.black,
                      ),
                    ),
                  ),
                ],
              ),
              pw.Divider(thickness: 1.2),
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'SHIP TO (RECEIVER):',
                          style: pw.TextStyle(
                            fontSize: 8.5,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          inv.partyName,
                          style: pw.TextStyle(
                            fontSize: 13,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (party != null && party.phone.isNotEmpty)
                          pw.Text(
                            'Ph: ${party.phone}',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        if (party != null && party.address.isNotEmpty)
                          pw.Text(
                            party.address,
                            style: const pw.TextStyle(fontSize: 9.5),
                          ),
                      ],
                    ),
                  ),
                  pw.SizedBox(width: 12),
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data:
                        'BILL:${inv.billNo}|AMT:${inv.grandTotal.toStringAsFixed(2)}',
                    width: 64,
                    height: 64,
                  ),
                ],
              ),
              pw.SizedBox(height: 10),
              pw.Container(
                padding: const pw.EdgeInsets.all(8),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  borderRadius: pw.BorderRadius.circular(4),
                ),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'CONTENTS (${inv.items.length} items • Total Qty: $qtyLabel)',
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 4),
                    for (final it in inv.items.take(8))
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Expanded(
                            child: pw.Text(
                              '• ${it.name}',
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                          pw.Text(
                            '${it.qty.toStringAsFixed(it.qty % 1 == 0 ? 0 : 1)} ${it.unit}',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    if (inv.items.length > 8)
                      pw.Text(
                        '+ ${inv.items.length - 8} more items',
                        style: const pw.TextStyle(
                          fontSize: 8.5,
                          color: PdfColors.grey700,
                        ),
                      ),
                  ],
                ),
              ),
              if (note.trim().isNotEmpty) ...[
                pw.SizedBox(height: 8),
                pw.Text(
                  'Handling Note: ${note.trim()}',
                  style: const pw.TextStyle(fontSize: 9),
                ),
              ],
              pw.Spacer(),
              pw.Divider(thickness: 0.8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'FROM: ${biz.name}',
                        style: pw.TextStyle(
                          fontSize: 9.5,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (biz.phone.isNotEmpty)
                        pw.Text(
                          'Ph: ${biz.phone}',
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                      if (biz.address.isNotEmpty)
                        pw.Text(
                          biz.address,
                          style: const pw.TextStyle(fontSize: 8.5),
                        ),
                    ],
                  ),
                  pw.Text(
                    'Value: $sym${inv.grandTotal.toStringAsFixed(2)}',
                    style: pw.TextStyle(
                      fontSize: 10.5,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return doc.save();
  }

  static Future<void> printParcelKit({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    PartyAccount? party,
    String note = '',
  }) async {
    await Printing.layoutPdf(
      name: '${inv.billNo}_parcel_kit',
      onLayout: (_) =>
          buildParcelKitPdf(biz: biz, inv: inv, party: party, note: note),
    );
  }

  static pw.Widget _buildThermalBody(
    BusinessProfile biz,
    InvoiceRecord inv,
    InvoiceTemplateConfig cfg,
    String sym,
    String dtStr,
    bool is58,
    pw.MemoryImage? logoImage,
    InvoiceExtraMeta extraMeta,
  ) {
    final fs = is58 ? 7.5 : 9.0;
    final fsSmall = is58 ? 6.5 : 7.8;
    final heading = _docHeading(biz, inv);
    final upiData = biz.upiId.isNotEmpty
        ? KhataOfflineDb.instance.native.buildUpiQr(
            biz.upiId,
            biz.name,
            inv.grandTotal,
            inv.billNo,
          )
        : '';

    if (look.motif == InvoiceLookMotif.grid) {
      return _buildGridPdfBody(
        biz: biz,
        inv: inv,
        cfg: cfg,
        sym: sym,
        dtStr: dtStr,
        dueStr: dueStr,
        scale: scale,
        tint: tint,
        upiData: upiData,
        extraMeta: extraMeta,
      );
    }

    if (look.motif == InvoiceLookMotif.traditionalBoxed) {
      return _buildTraditionalPdfBody(
        biz: biz,
        inv: inv,
        cfg: cfg,
        sym: sym,
        dtStr: dtStr,
        dueStr: dueStr,
        scale: scale,
        primary: primary,
        upiData: upiData,
        extraMeta: extraMeta,
        hsnRows: hsnRows,
      );
    }

    final isMinimalClean = look.motif == InvoiceLookMotif.clean;
    final isFreshStyle = look.motif == InvoiceLookMotif.fresh;
    final isClassicHeader = look.motif == InvoiceLookMotif.classicHeader;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        if (logoImage != null) ...[
          pw.Center(
            child: pw.Container(
              width: is58 ? 32 : 42,
              height: is58 ? 32 : 42,
              child: pw.Image(logoImage, fit: pw.BoxFit.contain),
            ),
          ),
          pw.SizedBox(height: 3),
        ],
        pw.Center(
          child: pw.Text(
            biz.name,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: fs + 3,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        if (biz.address.isNotEmpty)
          pw.Center(
            child: pw.Text(
              biz.address,
              textAlign: pw.TextAlign.center,
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ),
        if (biz.phone.isNotEmpty)
          pw.Center(
            child: pw.Text(
              'Ph: ${biz.phone}',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ),
        if (cfg.showGstin && biz.gstin.isNotEmpty)
          pw.Center(
            child: pw.Text(
              'GSTIN: ${biz.gstin}',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ),
        pw.SizedBox(height: 4),
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 2),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(width: 0.6, style: pw.BorderStyle.dashed),
              bottom: pw.BorderSide(width: 0.6, style: pw.BorderStyle.dashed),
            ),
          ),
          child: pw.Center(
            child: pw.Text(
              heading,
              style: pw.TextStyle(fontSize: fs, fontWeight: pw.FontWeight.bold),
            ),
          ),
        ),
        pw.SizedBox(height: 3),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Bill No: ${inv.billNo}',
              style: pw.TextStyle(
                fontSize: fsSmall,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.Text(
              'Date: ${DateFormat('dd/MM/yy').format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt))}',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ],
        ),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'Time: ${DateFormat('h:mm a').format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt)).toLowerCase()}',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
            pw.Text(
              'Items: ${inv.items.length}',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ],
        ),
        if (inv.partyName.isNotEmpty && inv.partyName != 'Walk-in Customer')
          pw.Text(
            'Customer: ${inv.partyName}',
            style: pw.TextStyle(fontSize: fsSmall),
          ),
        if (biz.taxMode == TaxMode.indiaGst)
          pw.Text('Reverse charge: No', style: pw.TextStyle(fontSize: fsSmall)),
        pw.Divider(thickness: 0.8),
        pw.Row(
          children: [
            pw.Expanded(
              flex: 5,
              child: pw.Text(
                'Item',
                style: pw.TextStyle(
                  fontSize: fsSmall,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              flex: 2,
              child: pw.Text(
                'Qty',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: fsSmall,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                'Amount',
                textAlign: pw.TextAlign.right,
                style: pw.TextStyle(
                  fontSize: fsSmall,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        pw.Divider(thickness: 0.6),
        for (final it in inv.items)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 5,
                  child: pw.Text(
                    it.name,
                    style: pw.TextStyle(fontSize: fsSmall),
                  ),
                ),
                pw.Expanded(
                  flex: 2,
                  child: pw.Text(
                    it.qty.toStringAsFixed(it.qty % 1 == 0 ? 0 : 1),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(fontSize: fsSmall),
                  ),
                ),
                pw.Expanded(
                  flex: 3,
                  child: pw.Text(
                    it.lineTotal.toStringAsFixed(2),
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: fsSmall,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              flex: 3,
              child: pw.Text(
                'Total Qty: ${inv.items.fold<double>(0, (a, b) => a + b.qty).toStringAsFixed(0)}',
                style: pw.TextStyle(fontSize: fsSmall),
              ),
            ),
            pw.Expanded(
              flex: 7,
              child: pw.Column(
                children: [
                  _tRow(
                    inv.taxTotal > 0 ? 'Taxable value' : 'Subtotal',
                    inv.subtotal.toStringAsFixed(2),
                    fsSmall,
                  ),
                  if (inv.discountTotal > 0)
                    _tRow(
                      'Discount',
                      '-${inv.discountTotal.toStringAsFixed(2)}',
                      fsSmall,
                    ),
                  if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                    _tRow(
                      'CGST',
                      (inv.taxTotal / 2).toStringAsFixed(2),
                      fsSmall,
                    ),
                    _tRow(
                      'SGST',
                      (inv.taxTotal / 2).toStringAsFixed(2),
                      fsSmall,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        pw.Divider(thickness: 0.8),
        _tRow(
          'Grand Total',
          '$sym${inv.grandTotal.toStringAsFixed(2)}',
          fs + 1.5,
          bold: true,
        ),
        pw.Divider(thickness: 0.8),
        pw.Text(
          formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode),
          style: pw.TextStyle(fontSize: fsSmall),
        ),
        pw.SizedBox(height: 2),
        _tRow('Paid by', formatPaymentLabel(inv.paymentModes), fsSmall),
        if (inv.dueAmount > 0)
          _tRow(
            'Balance Due',
            '$sym${inv.dueAmount.toStringAsFixed(2)}',
            fsSmall,
            bold: true,
          ),
        if (cfg.showUpiQr && upiData.isNotEmpty) ...[
          pw.SizedBox(height: 6),
          pw.Center(
            child: pw.BarcodeWidget(
              barcode: pw.Barcode.qrCode(),
              data: upiData,
              width: is58 ? 52 : 68,
              height: is58 ? 52 : 68,
            ),
          ),
          pw.Center(
            child: pw.Text(
              'Scan to Pay via UPI',
              style: pw.TextStyle(fontSize: fsSmall),
            ),
          ),
        ],
        pw.SizedBox(height: 6),
        pw.Center(
          child: pw.Text(
            cfg.footerNote,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(fontSize: fsSmall),
          ),
        ),
      ],
    );
  }

  static pw.Widget _tRow(String l, String r, double size, {bool bold = false}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          l,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
        pw.Text(
          r,
          style: pw.TextStyle(
            fontSize: size,
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          ),
        ),
      ],
    );
  }

  static List<pw.Widget> _buildA4Body(
    BusinessProfile biz,
    InvoiceRecord inv,
    InvoiceTemplateConfig cfg,
    InvoiceLookTheme look,
    String sym,
    String dtStr,
    bool isA5,
    pw.MemoryImage? logoImage,
    InvoiceExtraMeta extraMeta,
  ) {
    final primary = _toPdfColor(cfg.effectivePrimary);
    final accent = _toPdfColor(cfg.effectiveAccent);
    final tint = _toPdfColor(cfg.effectiveTint);
    final dueStr = extraMeta.dueDateMs != null
        ? DateFormat('dd MMM yyyy')
              .format(DateTime.fromMillisecondsSinceEpoch(extraMeta.dueDateMs!))
        : '';
    final taxRates = computeTaxRateSummaries(inv.items);
    final hsnRows = computeHsnSummaries(inv.items);
    final layout = cfg.layout;
    final heading = _docHeading(biz, inv);
    final isClassicBoxed =
        layout == InvoiceLayoutStyle.a4Classic ||
        look.motif == InvoiceLookMotif.traditionalBoxed ||
        look.motif == InvoiceLookMotif.monochrome;
    final isSolidBanner =
        layout == InvoiceLayoutStyle.a4Banner ||
        look.motif == InvoiceLookMotif.solidBanner ||
        look.motif == InvoiceLookMotif.boldAccent ||
        (look.motif == InvoiceLookMotif.accentBar &&
            layout == InvoiceLayoutStyle.a4Modern);
    final isDoubleFrame = look.motif == InvoiceLookMotif.doubleFrame;
    final isPillHeader =
        look.motif == InvoiceLookMotif.pillHeader ||
        look.motif == InvoiceLookMotif.shopBill;
    final isGridTable =
        isClassicBoxed ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.bannerSplit ||
        look.motif == InvoiceLookMotif.checker;
    final scale = isA5 ? 0.85 : 1.0;

    final upiData = biz.upiId.isNotEmpty
        ? KhataOfflineDb.instance.native.buildUpiQr(
            biz.upiId,
            biz.name,
            inv.grandTotal,
            inv.billNo,
          )
        : '';

    if (look.motif == InvoiceLookMotif.grid) {
      return _buildGridPdfBody(
        biz: biz,
        inv: inv,
        cfg: cfg,
        sym: sym,
        dtStr: dtStr,
        dueStr: dueStr,
        scale: scale,
        tint: tint,
        upiData: upiData,
        extraMeta: extraMeta,
      );
    }

    if (look.motif == InvoiceLookMotif.traditionalBoxed) {
      return _buildTraditionalPdfBody(
        biz: biz,
        inv: inv,
        cfg: cfg,
        sym: sym,
        dtStr: dtStr,
        dueStr: dueStr,
        scale: scale,
        primary: primary,
        upiData: upiData,
        extraMeta: extraMeta,
        hsnRows: hsnRows,
      );
    }

    final isMinimalClean = look.motif == InvoiceLookMotif.clean;
    final isFreshStyle = look.motif == InvoiceLookMotif.fresh;
    final isClassicHeader = look.motif == InvoiceLookMotif.classicHeader;

    final logoBox = logoImage == null
        ? null
        : pw.Container(
            width: 38 * scale,
            height: 38 * scale,
            margin: const pw.EdgeInsets.only(right: 10),
            padding: const pw.EdgeInsets.all(2),
            decoration: pw.BoxDecoration(
              color: PdfColors.white,
              borderRadius: pw.BorderRadius.circular(6),
            ),
            child: pw.Image(logoImage, fit: pw.BoxFit.contain),
          );

    final headerWidget = isSolidBanner
        ? pw.Container(
            padding: pw.EdgeInsets.all(isA5 ? 11 : 15),
            decoration: pw.BoxDecoration(
              color: primary,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      if (logoBox != null) logoBox,
                      pw.Expanded(
                        child: pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              biz.name,
                              style: pw.TextStyle(
                                color: PdfColors.white,
                                fontSize: 18 * scale,
                                fontWeight: pw.FontWeight.bold,
                              ),
                            ),
                            if (biz.ownerName.isNotEmpty)
                              pw.Text(
                                'Prop: ${biz.ownerName}',
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 8.5 * scale,
                                ),
                              ),
                            if (biz.address.isNotEmpty)
                              pw.Text(
                                biz.address,
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 9 * scale,
                                ),
                              ),
                            if (biz.phone.isNotEmpty)
                              pw.Text(
                                'Ph: ${biz.phone}',
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 9 * scale,
                                ),
                              ),
                            if (cfg.showGstin && biz.gstin.isNotEmpty)
                              pw.Text(
                                'GSTIN: ${biz.gstin}',
                                style: pw.TextStyle(
                                  color: PdfColors.white,
                                  fontSize: 9 * scale,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      heading,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 14 * scale,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Bill #: ${inv.billNo}',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 10 * scale,
                      ),
                    ),
                    pw.Text(
                      dtStr,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 8.5 * scale,
                      ),
                    ),
                    if (extraMeta.poNumber.isNotEmpty)
                      pw.Text(
                        'PO: ${extraMeta.poNumber}',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 8 * scale,
                        ),
                      ),
                    if (dueStr.isNotEmpty)
                      pw.Text(
                        'Due: $dueStr',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 8 * scale,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          )
        : pw.Container(
            padding: pw.EdgeInsets.all(isPillHeader ? 10 : 0),
            decoration: pw.BoxDecoration(
              color: isPillHeader ? tint : null,
              borderRadius: isPillHeader ? pw.BorderRadius.circular(8) : null,
              border: isPillHeader
                  ? pw.Border.all(color: accent, width: 1)
                  : pw.Border(
                      bottom: pw.BorderSide(color: accent, width: 2),
                      top: isDoubleFrame
                          ? pw.BorderSide(color: primary, width: 3)
                          : pw.BorderSide.none,
                    ),
            ),
            child: pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 8),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Expanded(
                    child: pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logoBox != null) logoBox,
                        pw.Expanded(
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              if (isDoubleFrame) pw.SizedBox(height: 4),
                              pw.Text(
                                biz.name,
                                style: pw.TextStyle(
                                  color: primary,
                                  fontSize: 18 * scale,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              if (biz.ownerName.isNotEmpty)
                                pw.Text(
                                  'Prop: ${biz.ownerName}',
                                  style: pw.TextStyle(
                                    fontSize: 8.5 * scale,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              if (biz.address.isNotEmpty)
                                pw.Text(
                                  biz.address,
                                  style: pw.TextStyle(
                                    fontSize: 9 * scale,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              if (biz.phone.isNotEmpty)
                                pw.Text(
                                  'Ph: ${biz.phone}',
                                  style: pw.TextStyle(
                                    fontSize: 9 * scale,
                                    color: PdfColors.grey700,
                                  ),
                                ),
                              if (cfg.showGstin && biz.gstin.isNotEmpty)
                                pw.Text(
                                  'GSTIN: ${biz.gstin}',
                                  style: pw.TextStyle(
                                    fontSize: 9 * scale,
                                    color: primary,
                                    fontWeight: pw.FontWeight.bold,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      if (isDoubleFrame) pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: pw.BoxDecoration(
                          color: tint,
                          borderRadius: pw.BorderRadius.circular(4),
                          border: pw.Border.all(color: accent, width: 0.7),
                        ),
                        child: pw.Text(
                          heading,
                          style: pw.TextStyle(
                            color: primary,
                            fontSize: 11 * scale,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'Bill #: ${inv.billNo}',
                        style: pw.TextStyle(
                          fontSize: 10 * scale,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        dtStr,
                        style: pw.TextStyle(
                          fontSize: 8.5 * scale,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );

    final metaSection =
        (layout == InvoiceLayoutStyle.a4Framed ||
            look.motif == InvoiceLookMotif.compactTwoCol ||
            look.motif == InvoiceLookMotif.traditionalBoxed)
        ? pw.Container(
            margin: const pw.EdgeInsets.only(top: 9),
            decoration: pw.BoxDecoration(
              border: pw.Border.all(
                color: isGridTable ? PdfColors.grey800 : PdfColors.grey400,
                width: isGridTable ? 0.9 : 0.8,
              ),
              borderRadius: pw.BorderRadius.circular(isGridTable ? 0 : 4),
            ),
            child: pw.Row(
              children: [
                _metaCell('BILL TO', inv.partyName),
                _metaCell('INVOICE NO', inv.billNo),
                _metaCell('STATUS', inv.status.toUpperCase()),
                _metaCell('PAYMENT', formatPaymentLabel(inv.paymentModes)),
              ],
            ),
          )
        : pw.Container(
            margin: const pw.EdgeInsets.only(top: 9),
            padding: pw.EdgeInsets.all(isA5 ? 7 : 9),
            decoration: pw.BoxDecoration(
              color: isClassicBoxed ? PdfColors.white : tint,
              border: pw.Border.all(
                color: isClassicBoxed ? PdfColors.grey700 : accent,
                width: isClassicBoxed ? 0.9 : 0.6,
              ),
              borderRadius: pw.BorderRadius.circular(isClassicBoxed ? 0 : 6),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'BILL TO',
                      style: pw.TextStyle(
                        fontSize: 8 * scale,
                        color: PdfColors.grey700,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      inv.partyName,
                      style: pw.TextStyle(
                        fontSize: 11 * scale,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    if (extraMeta.shipToName.isNotEmpty ||
                        extraMeta.shipToAddress.isNotEmpty) ...[
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'SHIP TO: ${[extraMeta.shipToName, extraMeta.shipToAddress].where((s) => s.isNotEmpty).join(', ')}',
                        style: pw.TextStyle(
                          fontSize: 8 * scale,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Payment: ${inv.paymentModes.toUpperCase()}',
                      style: pw.TextStyle(fontSize: 9 * scale),
                    ),
                    pw.Text(
                      'Status: ${inv.status.toUpperCase()}',
                      style: pw.TextStyle(
                        fontSize: 9 * scale,
                        fontWeight: pw.FontWeight.bold,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );

    final headers = <String>[
      '#',
      'Item Description',
      if (cfg.showHsn) 'HSN',
      'Qty',
      'Rate',
      if (cfg.showTaxBreakup) 'GST %',
      'Amount',
    ];

    final dataRows = <List<String>>[
      for (int i = 0; i < inv.items.length; i++)
        [
          '${i + 1}',
          inv.items[i].name,
          if (cfg.showHsn)
            inv.items[i].hsnCode.isEmpty ? '-' : inv.items[i].hsnCode,
          '${inv.items[i].qty.toStringAsFixed(inv.items[i].qty % 1 == 0 ? 0 : 1)} ${inv.items[i].unit}',
          '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
          if (cfg.showTaxBreakup) '${inv.items[i].taxRate.toStringAsFixed(0)}%',
          '$sym${inv.items[i].lineTotal.toStringAsFixed(2)}',
        ],
    ];

    return [
      headerWidget,
      metaSection,
      pw.SizedBox(height: 10),
      pw.TableHelper.fromTextArray(
        headers: headers,
        data: dataRows,
        headerStyle: pw.TextStyle(
          color:
              (isClassicBoxed ||
                  isClassicHeader ||
                  isMinimalClean ||
                  isFreshStyle)
              ? PdfColors.black
              : PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 9 * scale,
        ),
        headerDecoration: pw.BoxDecoration(
          color: (isClassicBoxed || isClassicHeader)
              ? PdfColors.grey200
              : ((isMinimalClean || isFreshStyle) ? PdfColors.white : primary),
          border: (isMinimalClean || isFreshStyle)
              ? pw.Border(
                  top: pw.BorderSide(
                    color: isMinimalClean ? PdfColors.grey600 : primary,
                    width: 1,
                  ),
                  bottom: pw.BorderSide(
                    color: isMinimalClean ? PdfColors.grey600 : primary,
                    width: 1,
                  ),
                )
              : null,
        ),
        oddRowDecoration: isFreshStyle ? pw.BoxDecoration(color: tint) : null,
        cellStyle: pw.TextStyle(fontSize: 9 * scale),
        cellPadding: pw.EdgeInsets.symmetric(
          horizontal: isA5 ? 4 : 6,
          vertical: isA5 ? 4 : 6,
        ),
        border: pw.TableBorder.all(
          color: isGridTable ? PdfColors.grey800 : PdfColors.grey300,
          width: isGridTable ? 0.8 : 0.5,
        ),
        cellAlignments: {
          0: pw.Alignment.center,
          1: pw.Alignment.centerLeft,
          for (int c = 2; c < headers.length; c++) c: pw.Alignment.centerRight,
        },
      ),
      pw.SizedBox(height: 12),
      pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // Left: Amount in Words, Bank Details, UPI QR & Footer Note
          pw.Expanded(
            flex: 5,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                  style: pw.TextStyle(
                    fontSize: 8.5 * scale,
                    fontStyle: pw.FontStyle.italic,
                    color: PdfColors.grey800,
                  ),
                ),
                if (cfg.showTaxBreakup &&
                    look.motif != InvoiceLookMotif.traditionalBoxed &&
                    taxRates.isNotEmpty) ...[
                  pw.SizedBox(height: 6),
                  pw.TableHelper.fromTextArray(
                    headers: const ['Tax Rate', 'Taxable Value', 'GST'],
                    data: [
                      for (final tr in taxRates)
                        [
                          '${tr.taxRate.toStringAsFixed(0)}%',
                          '$sym${tr.taxableValue.toStringAsFixed(2)}',
                          '$sym${tr.totalTax.toStringAsFixed(2)}',
                        ],
                    ],
                    headerStyle: pw.TextStyle(
                      color: PdfColors.white,
                      fontWeight: pw.FontWeight.bold,
                      fontSize: 7.5 * scale,
                    ),
                    headerDecoration: pw.BoxDecoration(color: primary),
                    cellStyle: pw.TextStyle(fontSize: 7.5 * scale),
                    cellPadding: const pw.EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2.5,
                    ),
                  ),
                ],
                pw.SizedBox(height: 8),
                if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                  pw.Row(
                    children: [
                      pw.BarcodeWidget(
                        barcode: pw.Barcode.qrCode(),
                        data: upiData,
                        width: isA5 ? 52 : 64,
                        height: isA5 ? 52 : 64,
                      ),
                      pw.SizedBox(width: 8),
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Scan to Pay via UPI',
                            style: pw.TextStyle(
                              fontSize: 9.5 * scale,
                              fontWeight: pw.FontWeight.bold,
                              color: primary,
                            ),
                          ),
                          pw.Text(
                            biz.upiId,
                            style: pw.TextStyle(
                              fontSize: 8.5 * scale,
                              color: PdfColors.grey700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 8),
                ],
                if (biz.hasBankDetails) ...[
                  pw.Text(
                    'Bank Details:',
                    style: pw.TextStyle(
                      fontSize: 8.5 * scale,
                      fontWeight: pw.FontWeight.bold,
                      color: primary,
                    ),
                  ),
                  if (biz.bankHolder.isNotEmpty)
                    pw.Text(
                      'A/c Name: ${biz.bankHolder}',
                      style: pw.TextStyle(fontSize: 8 * scale),
                    ),
                  if (biz.bankName.isNotEmpty)
                    pw.Text(
                      'Bank: ${biz.bankName}',
                      style: pw.TextStyle(fontSize: 8 * scale),
                    ),
                  if (biz.bankAccountNo.isNotEmpty)
                    pw.Text(
                      'A/c No: ${biz.bankAccountNo}${biz.bankIfsc.isNotEmpty ? ' • IFSC: ${biz.bankIfsc}' : ''}',
                      style: pw.TextStyle(fontSize: 8 * scale),
                    ),
                  pw.SizedBox(height: 8),
                ],
                pw.Text(
                  'Terms & Note:',
                  style: pw.TextStyle(
                    fontSize: 8.5 * scale,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Text(
                  extraMeta.terms.isNotEmpty
                      ? extraMeta.terms
                      : (extraMeta.notes.isNotEmpty
                            ? extraMeta.notes
                            : cfg.footerNote),
                  style: pw.TextStyle(
                    fontSize: 9 * scale,
                    color: PdfColors.grey800,
                  ),
                ),
              ],
            ),
          ),
          pw.SizedBox(width: 18),
          // Right: Totals & Tax Summary
          pw.Expanded(
            flex: 4,
            child: pw.Container(
              decoration: pw.BoxDecoration(
                border: pw.Border.all(
                  color: isClassicBoxed ? PdfColors.grey800 : accent,
                  width: 0.8,
                ),
                borderRadius: pw.BorderRadius.circular(isClassicBoxed ? 0 : 6),
              ),
              child: pw.Column(
                children: [
                  _a4TotalLine(
                    'Subtotal',
                    '$sym${inv.subtotal.toStringAsFixed(2)}',
                  ),
                  if (inv.discountTotal > 0)
                    _a4TotalLine(
                      'Discount',
                      '-$sym${inv.discountTotal.toStringAsFixed(2)}',
                    ),
                  if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                    _a4TotalLine(
                      'CGST',
                      '$sym${(inv.taxTotal / 2).toStringAsFixed(2)}',
                    ),
                    _a4TotalLine(
                      'SGST',
                      '$sym${(inv.taxTotal / 2).toStringAsFixed(2)}',
                    ),
                  ],
                  if (inv.roundOff != 0)
                    _a4TotalLine(
                      'Round Off',
                      '$sym${inv.roundOff.toStringAsFixed(2)}',
                    ),
                  pw.Container(
                    color: isClassicBoxed ? PdfColors.grey200 : primary,
                    padding: const pw.EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    child: pw.Row(
                      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                      children: [
                        pw.Text(
                          'GRAND TOTAL',
                          style: pw.TextStyle(
                            color: isClassicBoxed
                                ? PdfColors.black
                                : PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 10.5 * scale,
                          ),
                        ),
                        pw.Text(
                          '$sym${inv.grandTotal.toStringAsFixed(2)}',
                          style: pw.TextStyle(
                            color: isClassicBoxed
                                ? PdfColors.black
                                : PdfColors.white,
                            fontWeight: pw.FontWeight.bold,
                            fontSize: 11.5 * scale,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _a4TotalLine(
                    'Paid',
                    '$sym${inv.paidAmount.toStringAsFixed(2)}',
                  ),
                  if (inv.dueAmount > 0)
                    _a4TotalLine(
                      'Balance Due',
                      '$sym${inv.dueAmount.toStringAsFixed(2)}',
                      bold: true,
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      if (cfg.showTaxBreakup &&
          look.motif == InvoiceLookMotif.traditionalBoxed &&
          hsnRows.isNotEmpty) ...[
        pw.SizedBox(height: 10),
        pw.TableHelper.fromTextArray(
          headers: const [
            'HSN/SAC',
            'Taxable Value',
            'CGST',
            'SGST',
            'Total Tax',
          ],
          data: [
            for (final hr in hsnRows)
              [
                hr.hsnCode,
                '$sym${hr.taxableValue.toStringAsFixed(2)}',
                '$sym${hr.cgst.toStringAsFixed(2)}',
                '$sym${hr.sgst.toStringAsFixed(2)}',
                '$sym${hr.totalTax.toStringAsFixed(2)}',
              ],
          ],
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            fontSize: 8 * scale,
          ),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          cellStyle: pw.TextStyle(fontSize: 8 * scale),
          border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.6),
        ),
      ],
      if (cfg.showSignature) ...[
        pw.SizedBox(height: isA5 ? 18 : 26),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.end,
          children: [
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Container(width: 140, height: 1, color: PdfColors.grey700),
                pw.SizedBox(height: 4),
                pw.Text(
                  'For ${biz.name}',
                  style: pw.TextStyle(
                    fontSize: 9 * scale,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Authorised Signatory',
                  style: pw.TextStyle(
                    fontSize: 8 * scale,
                    color: PdfColors.grey700,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ];
  }

  /// Authentic Khazana Grid PDF Layout with shaded vertical columns (Screenshot 2).
  static List<pw.Widget> _buildGridPdfBody({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    required InvoiceTemplateConfig cfg,
    required String sym,
    required String dtStr,
    required String dueStr,
    required double scale,
    required PdfColor tint,
    required String upiData,
    required InvoiceExtraMeta extraMeta,
  }) {
    final totalQty = inv.items.fold<double>(0, (a, b) => a + b.qty);
    return [
      pw.Center(
        child: pw.Text(
          'Tax Invoice',
          style: pw.TextStyle(
            fontSize: 12 * scale,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      pw.SizedBox(height: 6),
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey700, width: 0.9),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.grey700, width: 0.7),
                ),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    biz.name.toUpperCase(),
                    style: pw.TextStyle(
                      fontSize: 13 * scale,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  if (biz.address.isNotEmpty)
                    pw.Text(
                      biz.address,
                      style: pw.TextStyle(fontSize: 8.5 * scale),
                    ),
                  if (cfg.showGstin && biz.gstin.isNotEmpty)
                    pw.Text(
                      'GSTIN: ${biz.gstin}',
                      style: pw.TextStyle(
                        fontSize: 8.5 * scale,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 6,
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(
                          color: PdfColors.grey700,
                          width: 0.7,
                        ),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Bill to',
                          style: pw.TextStyle(
                            fontSize: 8 * scale,
                            color: PdfColors.grey700,
                          ),
                        ),
                        pw.Text(
                          inv.partyName,
                          style: pw.TextStyle(
                            fontSize: 10 * scale,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (extraMeta.shipToName.isNotEmpty) ...[
                          pw.SizedBox(height: 5),
                          pw.Text(
                            'Ship to',
                            style: pw.TextStyle(
                              fontSize: 8 * scale,
                              color: PdfColors.grey700,
                            ),
                          ),
                          pw.Text(
                            [
                              extraMeta.shipToName,
                              extraMeta.shipToAddress,
                            ].where((s) => s.isNotEmpty).join(', '),
                            style: pw.TextStyle(fontSize: 8.5 * scale),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                pw.Expanded(
                  flex: 5,
                  child: pw.Padding(
                    padding: const pw.EdgeInsets.all(8),
                    child: pw.Column(
                      children: [
                        _tRow(
                          'Invoice no.',
                          inv.billNo,
                          8.5 * scale,
                          bold: true,
                        ),
                        _tRow('Date', dtStr, 8.5 * scale),
                        if (extraMeta.poNumber.isNotEmpty)
                          _tRow('P.O. number', extraMeta.poNumber, 8.5 * scale),
                        _tRow(
                          'Reverse charge',
                          extraMeta.reverseCharge ? 'Yes' : 'No',
                          8.5 * scale,
                        ),
                        if (dueStr.isNotEmpty)
                          _tRow('Due by', dueStr, 8.5 * scale),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.TableHelper.fromTextArray(
              headers: [
                'Sl',
                'Description of goods',
                if (cfg.showHsn) 'HSN',
                'Qty',
                'Rate',
                'TOTAL',
              ],
              data: [
                for (int i = 0; i < inv.items.length; i++)
                  [
                    '${i + 1}',
                    inv.items[i].name,
                    if (cfg.showHsn)
                      inv.items[i].hsnCode.isEmpty ? '-' : inv.items[i].hsnCode,
                    '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                    '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
                    '$sym${inv.items[i].lineTotal.toStringAsFixed(2)}',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 8.5 * scale,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: pw.BoxDecoration(color: tint),
              cellStyle: pw.TextStyle(fontSize: 8.5 * scale),
              border: pw.TableBorder.all(color: PdfColors.grey700, width: 0.7),
            ),
            pw.Container(
              color: tint,
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'Subtotal (Qty: ${totalQty.toStringAsFixed(0)})',
                    style: pw.TextStyle(
                      fontSize: 9 * scale,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    '$sym${inv.grandTotal.toStringAsFixed(2)}',
                    style: pw.TextStyle(
                      fontSize: 10 * scale,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (biz.hasBankDetails)
                          pw.Text(
                            'Bank: ${biz.bankName} • ${biz.bankAccountNo}',
                            style: pw.TextStyle(fontSize: 8 * scale),
                          ),
                        pw.Text(
                          'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                          style: pw.TextStyle(fontSize: 8 * scale),
                        ),
                      ],
                    ),
                  ),
                  if (cfg.showUpiQr && upiData.isNotEmpty)
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: upiData,
                      width: 48,
                      height: 48,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  /// Authentic Khazana Traditional Boxed GST PDF with HSN Tax Analysis Table (Screenshot 4).
  static List<pw.Widget> _buildTraditionalPdfBody({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    required InvoiceTemplateConfig cfg,
    required String sym,
    required String dtStr,
    required String dueStr,
    required double scale,
    required PdfColor primary,
    required String upiData,
    required InvoiceExtraMeta extraMeta,
    required List<HsnTaxSummary> hsnRows,
  }) {
    return [
      pw.Center(
        child: pw.Text(
          'TAX INVOICE',
          style: pw.TextStyle(
            fontSize: 12 * scale,
            fontWeight: pw.FontWeight.bold,
            color: primary,
          ),
        ),
      ),
      pw.SizedBox(height: 6),
      pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.black, width: 1.0),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.stretch,
          children: [
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        right: pw.BorderSide(
                          color: PdfColors.black,
                          width: 0.8,
                        ),
                        bottom: pw.BorderSide(
                          color: PdfColors.black,
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          biz.name,
                          style: pw.TextStyle(
                            fontSize: 12 * scale,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        if (biz.address.isNotEmpty)
                          pw.Text(
                            biz.address,
                            style: pw.TextStyle(fontSize: 8 * scale),
                          ),
                        if (cfg.showGstin && biz.gstin.isNotEmpty)
                          pw.Text(
                            'GSTIN: ${biz.gstin}',
                            style: pw.TextStyle(
                              fontSize: 8 * scale,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                pw.Expanded(
                  child: pw.Container(
                    padding: const pw.EdgeInsets.all(8),
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(
                          color: PdfColors.black,
                          width: 0.8,
                        ),
                      ),
                    ),
                    child: pw.Column(
                      children: [
                        _tRow('Invoice no.', inv.billNo, 8 * scale, bold: true),
                        _tRow('Date', dtStr, 8 * scale),
                        _tRow(
                          'Reverse charge',
                          extraMeta.reverseCharge ? 'Yes' : 'No',
                          8 * scale,
                        ),
                        if (dueStr.isNotEmpty)
                          _tRow('Due by', dueStr, 8 * scale),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: const pw.BoxDecoration(
                border: pw.Border(
                  bottom: pw.BorderSide(color: PdfColors.black, width: 0.8),
                ),
              ),
              child: pw.Text(
                'Bill to: ${inv.partyName}',
                style: pw.TextStyle(
                  fontSize: 9.5 * scale,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            pw.TableHelper.fromTextArray(
              headers: [
                'Sl',
                'Description of goods',
                'HSN/SAC',
                'Qty',
                'Rate',
                'Amount',
              ],
              data: [
                for (int i = 0; i < inv.items.length; i++)
                  [
                    '${i + 1}',
                    inv.items[i].name,
                    inv.items[i].hsnCode.isEmpty ? '-' : inv.items[i].hsnCode,
                    '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                    '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
                    '$sym${inv.items[i].lineTotal.toStringAsFixed(2)}',
                  ],
              ],
              headerStyle: pw.TextStyle(
                fontSize: 8 * scale,
                fontWeight: pw.FontWeight.bold,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.grey200,
              ),
              cellStyle: pw.TextStyle(fontSize: 8 * scale),
              border: pw.TableBorder.all(color: PdfColors.black, width: 0.7),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 5,
              ),
              child: pw.Column(
                children: [
                  _tRow(
                    'Subtotal',
                    '$sym${inv.subtotal.toStringAsFixed(2)}',
                    8.5 * scale,
                  ),
                  if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                    _tRow(
                      'CGST',
                      '$sym${(inv.taxTotal / 2).toStringAsFixed(2)}',
                      8.5 * scale,
                    ),
                    _tRow(
                      'SGST',
                      '$sym${(inv.taxTotal / 2).toStringAsFixed(2)}',
                      8.5 * scale,
                    ),
                  ],
                  pw.Divider(thickness: 0.8),
                  _tRow(
                    'TOTAL',
                    '$sym${inv.grandTotal.toStringAsFixed(2)}',
                    9.5 * scale,
                    bold: true,
                  ),
                ],
              ),
            ),
            if (cfg.showTaxBreakup && hsnRows.isNotEmpty)
              pw.TableHelper.fromTextArray(
                headers: const [
                  'HSN/SAC',
                  'Taxable Value',
                  'CGST',
                  'SGST',
                  'Total Tax',
                ],
                data: [
                  for (final hr in hsnRows)
                    [
                      hr.hsnCode,
                      '$sym${hr.taxableValue.toStringAsFixed(2)}',
                      '$sym${hr.cgst.toStringAsFixed(2)}',
                      '$sym${hr.sgst.toStringAsFixed(2)}',
                      '$sym${hr.totalTax.toStringAsFixed(2)}',
                    ],
                ],
                headerStyle: pw.TextStyle(
                  fontSize: 7.5 * scale,
                  fontWeight: pw.FontWeight.bold,
                ),
                headerDecoration: const pw.BoxDecoration(
                  color: PdfColors.grey200,
                ),
                cellStyle: pw.TextStyle(fontSize: 7.5 * scale),
                border: pw.TableBorder.all(color: PdfColors.black, width: 0.6),
              ),
            pw.Padding(
              padding: const pw.EdgeInsets.all(8),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.end,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                      style: pw.TextStyle(fontSize: 8 * scale),
                    ),
                  ),
                  if (cfg.showUpiQr && upiData.isNotEmpty)
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: upiData,
                      width: 46,
                      height: 46,
                    ),
                  pw.SizedBox(width: 12),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'For ${biz.name}',
                        style: pw.TextStyle(
                          fontSize: 8.5 * scale,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 12),
                      pw.Text(
                        'Authorised signatory',
                        style: pw.TextStyle(fontSize: 7.5 * scale),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ];
  }

  static pw.Widget _metaCell(String label, String val) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(7),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            right: pw.BorderSide(color: PdfColors.grey300, width: 0.6),
          ),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              label,
              style: pw.TextStyle(
                fontSize: 7.5,
                color: PdfColors.grey600,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              val,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _a4TotalLine(String k, String v, {bool bold = false}) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            k,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            v,
            style: pw.TextStyle(
              fontSize: 9.5,
              fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
