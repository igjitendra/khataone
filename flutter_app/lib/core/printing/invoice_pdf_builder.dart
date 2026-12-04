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
  }) async {
    final doc = pw.Document();
    final look = cfg.look;
    final sym = _pdfSymbol(biz);
    final dtStr = DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt));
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
          build: (_) =>
              _buildThermalBody(biz, inv, cfg, sym, dtStr, is58, logoImage),
        ),
      );
      return doc.save();
    }

    final isA5 = cfg.paperSize == 'a5';
    final pageFormat = isA5 ? PdfPageFormat.a5 : PdfPageFormat.a4;

    doc.addPage(
      pw.MultiPage(
        pageTheme: pw.PageTheme(
          pageFormat: pageFormat,
          margin: pw.EdgeInsets.all(isA5 ? 16 : 24),
          buildBackground: (_) => pw.FullPage(
            ignoreMargins: true,
            child: pw.Center(
              child: pw.Transform.rotate(
                angle: 0.52,
                child: pw.Text(
                  'KHATAONE',
                  style: pw.TextStyle(
                    fontSize: isA5 ? 40 : 58,
                    fontWeight: pw.FontWeight.bold,
                    color: const PdfColor(0.92, 0.93, 0.96),
                  ),
                ),
              ),
            ),
          ),
        ),
        footer: (_) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Powered by KhataOne',
                style: const pw.TextStyle(
                  fontSize: 7.5,
                  color: PdfColors.grey500,
                ),
              ),
              pw.Text(
                inv.billNo,
                style: const pw.TextStyle(
                  fontSize: 7.5,
                  color: PdfColors.grey500,
                ),
              ),
            ],
          ),
        ),
        build: (_) =>
            _buildA4Body(biz, inv, cfg, look, sym, dtStr, isA5, logoImage),
      ),
    );
    return doc.save();
  }

  static Future<void> printOrSave({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    required InvoiceTemplateConfig cfg,
  }) async {
    await Printing.layoutPdf(
      name: '${inv.billNo}_${biz.name}',
      onLayout: (_) => buildPdf(biz: biz, inv: inv, cfg: cfg),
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
        pw.Text(
          'Bill: ${inv.billNo}',
          style: pw.TextStyle(
            fontSize: fsSmall,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Text('Date: $dtStr', style: pw.TextStyle(fontSize: fsSmall)),
        pw.Text(
          'Party: ${inv.partyName}',
          style: pw.TextStyle(fontSize: fsSmall),
        ),
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        for (final it in inv.items) ...[
          pw.Text(
            it.name,
            style: pw.TextStyle(fontSize: fs, fontWeight: pw.FontWeight.bold),
          ),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                '${it.qty.toStringAsFixed(it.qty % 1 == 0 ? 0 : 1)} ${it.unit} x $sym${it.unitPrice.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: fsSmall),
              ),
              pw.Text(
                '$sym${it.lineTotal.toStringAsFixed(2)}',
                style: pw.TextStyle(fontSize: fs),
              ),
            ],
          ),
          pw.SizedBox(height: 2),
        ],
        pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed),
        _tRow('Subtotal', '$sym${inv.subtotal.toStringAsFixed(2)}', fsSmall),
        if (inv.discountTotal > 0)
          _tRow(
            'Discount',
            '-$sym${inv.discountTotal.toStringAsFixed(2)}',
            fsSmall,
          ),
        if (cfg.showTaxBreakup && inv.taxTotal > 0)
          _tRow('Tax / GST', '$sym${inv.taxTotal.toStringAsFixed(2)}', fsSmall),
        pw.Divider(thickness: 0.7),
        _tRow(
          'GRAND TOTAL',
          '$sym${inv.grandTotal.toStringAsFixed(2)}',
          fs + 1.5,
          bold: true,
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode),
          style: pw.TextStyle(fontSize: fsSmall),
        ),
        pw.SizedBox(height: 2),
        _tRow(
          'Paid (${inv.paymentModes.toUpperCase()})',
          '$sym${inv.paidAmount.toStringAsFixed(2)}',
          fsSmall,
        ),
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
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Text(
            'Powered by KhataOne',
            style: pw.TextStyle(
              fontSize: fsSmall - 0.8,
              color: PdfColors.grey600,
            ),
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
  ) {
    final primary = _toPdfColor(cfg.effectivePrimary);
    final accent = _toPdfColor(cfg.effectiveAccent);
    final tint = _toPdfColor(cfg.effectiveTint);
    final layout = cfg.layout;
    final heading = _docHeading(biz, inv);
    final isClassicBoxed =
        layout == InvoiceLayoutStyle.a4Classic ||
        look.motif == InvoiceLookMotif.traditionalBoxed ||
        look.motif == InvoiceLookMotif.monochrome;
    final isSolidBanner =
        layout == InvoiceLayoutStyle.a4Banner ||
        look.motif == InvoiceLookMotif.solidBanner ||
        (look.motif == InvoiceLookMotif.accentBar &&
            layout == InvoiceLayoutStyle.a4Modern);
    final isDoubleFrame = look.motif == InvoiceLookMotif.doubleFrame;
    final isPillHeader =
        look.motif == InvoiceLookMotif.pillHeader ||
        look.motif == InvoiceLookMotif.shopBill;
    final isGridTable =
        isClassicBoxed ||
        look.motif == InvoiceLookMotif.grid ||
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
          color: isClassicBoxed ? PdfColors.black : PdfColors.white,
          fontWeight: pw.FontWeight.bold,
          fontSize: 9 * scale,
        ),
        headerDecoration: pw.BoxDecoration(
          color: isClassicBoxed ? PdfColors.grey200 : primary,
        ),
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
                  cfg.footerNote,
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
