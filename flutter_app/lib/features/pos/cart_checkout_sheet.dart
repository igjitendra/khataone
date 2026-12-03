import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Full POS Cart, Wholesale Tiers, Active Offers, Tax Split, Customer Selection,
/// Split Payment & Thermal/PDF Receipt Generator (wired with Rust FFI ESC/POS & UPI QR).
class CartCheckoutPanel extends ConsumerStatefulWidget {
  final bool isEmbedded;
  const CartCheckoutPanel({super.key, required this.isEmbedded});

  @override
  ConsumerState<CartCheckoutPanel> createState() => _CartCheckoutPanelState();
}

class _CartCheckoutPanelState extends ConsumerState<CartCheckoutPanel> {
  String _paymentMode = 'cash';
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final customers = parties.where((p) => p.kind == 'customer').toList();
    final activeOffers = (ref.watch(offersProvider).valueOrNull ?? [])
        .where((o) => o.isActive)
        .toList();

    return Column(
      children: [
        // Header
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 10, 8),
          child: Row(
            children: [
              Text(
                '${s.cart} (${cart.totalItemsCount})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              if (cart.lines.isNotEmpty)
                TextButton.icon(
                  onPressed: () => ref.read(cartProvider.notifier).clear(),
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: Text(s.isHi ? 'खाली करें' : 'Clear'),
                ),
              if (!widget.isEmbedded)
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
            ],
          ),
        ),
        const Divider(height: 1),

        // Customer & Interstate selector
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String?>(
                  value: cart.selectedCustomer?.id,
                  isExpanded: true,
                  decoration: InputDecoration(
                    isDense: true,
                    labelText: s.isHi ? 'ग्राहक' : 'Customer',
                    prefixIcon: const Icon(Icons.person_outline, size: 18),
                  ),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(s.walkInCustomer),
                    ),
                    for (final c in customers)
                      DropdownMenuItem<String?>(
                        value: c.id,
                        child: Text(
                          '${c.name} (${c.phone})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (id) {
                    final found = id == null
                        ? null
                        : customers.firstWhere((c) => c.id == id);
                    ref.read(cartProvider.notifier).selectCustomer(found);
                  },
                ),
              ),
              if (biz?.taxMode == TaxMode.indiaGst) ...[
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('IGST'),
                  selected: cart.isInterstate,
                  onSelected: (v) =>
                      ref.read(cartProvider.notifier).setInterstate(v),
                ),
              ],
            ],
          ),
        ),

        // Document type selector: Invoice / Estimate / Delivery Challan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              for (final dt in [
                ('invoice', s.isHi ? 'बिल' : 'Invoice'),
                ('estimate', s.isHi ? 'अनुमान' : 'Estimate'),
                ('challan', s.isHi ? 'चालान' : 'Challan'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(dt.$2, style: const TextStyle(fontSize: 12)),
                    selected: cart.docType == dt.$1,
                    onSelected: (_) =>
                        ref.read(cartProvider.notifier).setDocType(dt.$1),
                  ),
                ),
            ],
          ),
        ),

        // Line items
        Expanded(
          child: cart.lines.isEmpty
              ? Center(
                  child: Text(
                    s.emptyCart,
                    style: const TextStyle(color: KhataColors.mutedSlate),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  itemCount: cart.lines.length,
                  separatorBuilder: (_, __) => const Divider(height: 12),
                  itemBuilder: (_, i) {
                    final line = cart.lines[i];
                    final lineTotal = totals.lineTaxes[i].lineTotal;
                    final hasTierApplied =
                        line.unitPrice < line.product.sellPrice;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: InkWell(
                                onTap: () => _showLineDiscountDialog(
                                  context,
                                  line,
                                  symbol,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            line.product.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        if (hasTierApplied) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 5,
                                              vertical: 1,
                                            ),
                                            decoration: BoxDecoration(
                                              color: KhataColors.emerald
                                                  .withOpacity(0.14),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'TIER',
                                              style: TextStyle(
                                                fontSize: 9,
                                                fontWeight: FontWeight.w800,
                                                color: KhataColors.emerald,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    Text(
                                      '$symbol${line.unitPrice.toStringAsFixed(2)} / ${line.product.unit}'
                                      '${line.product.taxRate > 0 ? ' • ${line.product.taxRate.toStringAsFixed(0)}% tax' : ''}'
                                      '${line.discountAmount > 0 ? ' • -$symbol${line.discountAmount.toStringAsFixed(0)} disc' : ''}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: KhataColors.mutedSlate,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.remove_circle_outline,
                                size: 20,
                              ),
                              onPressed: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQty(line.product.id, line.qty - 1),
                            ),
                            Text(
                              line.qty.toStringAsFixed(
                                line.qty % 1 == 0 ? 0 : 1,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.add_circle_outline,
                                size: 20,
                              ),
                              onPressed: () => ref
                                  .read(cartProvider.notifier)
                                  .updateQty(line.product.id, line.qty + 1),
                            ),
                            SizedBox(
                              width: 72,
                              child: Text(
                                '$symbol${lineTotal.toStringAsFixed(2)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (line.product.packUnit.isNotEmpty &&
                            line.product.packSize > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: ActionChip(
                              label: Text(
                                line.sellByPack
                                    ? 'Pack (${line.product.packUnit} = ${line.product.packSize.toStringAsFixed(0)} ${line.product.unit})'
                                    : 'Switch to ${line.product.packUnit}',
                                style: const TextStyle(fontSize: 11),
                              ),
                              onPressed: () => ref
                                  .read(cartProvider.notifier)
                                  .togglePackMode(line.product.id),
                            ),
                          ),
                      ],
                    );
                  },
                ),
        ),

        if (cart.lines.isNotEmpty) ...[
          // Active Offer Quick-Apply Chips
          if (activeOffers.isNotEmpty)
            SizedBox(
              height: 40,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: [
                  for (final o in activeOffers)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ActionChip(
                        avatar: const Icon(Icons.local_offer, size: 14),
                        label: Text(
                          '${o.title} (${o.discountPct.toStringAsFixed(0)}%)',
                          style: const TextStyle(fontSize: 11),
                        ),
                        onPressed: () {
                          final preDisc = totals.subtotal + totals.taxTotal;
                          if (preDisc < o.minBillAmount) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Requires min bill $symbol${o.minBillAmount.toStringAsFixed(0)}',
                                ),
                              ),
                            );
                            return;
                          }
                          final disc = (preDisc * o.discountPct / 100.0);
                          ref.read(cartProvider.notifier).setBillDiscount(disc);
                        },
                      ),
                    ),
                ],
              ),
            ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Wrap(
                  spacing: 6,
                  children: [
                    for (final m in [
                      ('cash', s.cash, Icons.payments_outlined),
                      ('upi', s.upi, Icons.qr_code_2),
                      ('card', s.card, Icons.credit_card),
                      ('due', s.creditDue, Icons.schedule),
                    ])
                      ChoiceChip(
                        avatar: Icon(m.$3, size: 16),
                        label: Text(m.$2),
                        selected: _paymentMode == m.$1,
                        onSelected: (_) => setState(() => _paymentMode = m.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                _SummaryRow(
                  s.subtotal,
                  '$symbol${totals.subtotal.toStringAsFixed(2)}',
                ),
                if (totals.discountTotal > 0)
                  _SummaryRow(
                    s.discount,
                    '-$symbol${totals.discountTotal.toStringAsFixed(2)}',
                  ),
                if (totals.cgstTotal > 0) ...[
                  _SummaryRow(
                    'CGST',
                    '$symbol${totals.cgstTotal.toStringAsFixed(2)}',
                  ),
                  _SummaryRow(
                    'SGST',
                    '$symbol${totals.sgstTotal.toStringAsFixed(2)}',
                  ),
                ],
                if (totals.igstTotal > 0)
                  _SummaryRow(
                    'IGST / Tax',
                    '$symbol${totals.igstTotal.toStringAsFixed(2)}',
                  ),
                if (totals.roundOff.abs() > 0.001)
                  _SummaryRow(
                    s.roundOff,
                    '$symbol${totals.roundOff.toStringAsFixed(2)}',
                  ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      s.grandTotal,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '$symbol${totals.grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: KhataColors.brandNavy,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => _completeCheckout(printReceipt: false),
                        child: Text(s.saveBill),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _saving
                            ? null
                            : () => _completeCheckout(printReceipt: true),
                        icon: const Icon(Icons.print),
                        label: Text(s.saveAndPrint),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Future<void> _showLineDiscountDialog(
    BuildContext context,
    CartLine line,
    String symbol,
  ) async {
    final ctrl = TextEditingController(
      text: line.discountAmount.toStringAsFixed(0),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Line Discount (${line.product.name})'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Discount Amount ($symbol)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(cartProvider.notifier)
                  .updateLineDiscount(
                    line.product.id,
                    double.tryParse(ctrl.text) ?? 0,
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Future<void> _completeCheckout({required bool printReceipt}) async {
    final biz = ref.read(businessProvider).valueOrNull;
    if (biz == null) return;
    final cart = ref.read(cartProvider);
    final totals = ref.read(cartTotalsProvider);
    if (cart.lines.isEmpty) return;

    setState(() => _saving = true);
    try {
      final paid = (cart.docType != 'invoice' || _paymentMode == 'due')
          ? 0.0
          : totals.grandTotal;
      final db = ref.read(khataDbProvider);
      final inv = await db.saveInvoice(
        biz: biz,
        docType: cart.docType,
        lines: cart.lines,
        totals: totals,
        partyId: cart.selectedCustomer?.id,
        partyName: cart.selectedCustomer?.name ?? 'Walk-in Customer',
        paidAmount: paid,
        paymentModes: _paymentMode,
      );
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(productsProvider);
      ref.invalidate(invoicesProvider);
      ref.invalidate(partiesProvider);

      if (!mounted) return;
      if (!widget.isEmbedded) Navigator.pop(context);

      if (printReceipt) {
        final cfg = await db.getPrinterConfig();
        if (cfg.ip.isNotEmpty) {
          final sent = await _tryThermalLanPrint(db, biz, inv, cfg);
          if (sent) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Bill ${inv.billNo} printed on thermal printer (${cfg.ip})',
                  ),
                ),
              );
            }
            return;
          }
        }
        await _printPdfReceipt(biz, inv);
      } else {
        await _showSuccessDialog(biz, inv);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _tryThermalLanPrint(
    KhataOfflineDb db,
    BusinessProfile biz,
    InvoiceRecord inv,
    ({String ip, int port, int cols, bool kickDrawer}) cfg,
  ) async {
    try {
      final bytes = db.buildEscposReceiptBytes(
        biz: biz,
        inv: inv,
        cols: cfg.cols,
        kickDrawer: cfg.kickDrawer,
      );
      final socket = await Socket.connect(
        cfg.ip,
        cfg.port,
        timeout: const Duration(seconds: 2),
      );
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _showSuccessDialog(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final db = ref.read(khataDbProvider);
    final upiUri = biz.upiId.isNotEmpty
        ? db.native.buildUpiQr(biz.upiId, biz.name, inv.grandTotal, inv.billNo)
        : '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: KhataColors.emerald),
            const SizedBox(width: 8),
            Text('Bill ${inv.billNo} Saved'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Total: ${biz.currencySymbol}${inv.grandTotal.toStringAsFixed(2)} (${inv.status.toUpperCase()})',
            ),
            if (upiUri.isNotEmpty && inv.dueAmount <= 0) ...[
              const SizedBox(height: 12),
              QrImageView(data: upiUri, size: 150),
              const Text('Scan UPI QR to Pay', style: TextStyle(fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _printPdfReceipt(biz, inv);
            },
            icon: const Icon(Icons.print),
            label: const Text('Print Receipt'),
          ),
        ],
      ),
    );
  }

  Future<void> _printPdfReceipt(BusinessProfile biz, InvoiceRecord inv) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (ctx) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.Text(
                biz.name,
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
            ),
            if (biz.address.isNotEmpty) pw.Center(child: pw.Text(biz.address)),
            if (biz.gstin.isNotEmpty)
              pw.Center(child: pw.Text('GSTIN: ${biz.gstin}')),
            pw.Divider(),
            pw.Text('Bill No: ${inv.billNo}   |   Party: ${inv.partyName}'),
            pw.SizedBox(height: 8),
            for (final item in inv.items)
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Expanded(
                    child: pw.Text(
                      '${item.name} (${item.qty} ${item.unit} x ${item.unitPrice})',
                    ),
                  ),
                  pw.Text(
                    '${biz.currencySymbol}${item.lineTotal.toStringAsFixed(2)}',
                  ),
                ],
              ),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Grand Total',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  '${biz.currencySymbol}${inv.grandTotal.toStringAsFixed(2)}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    await Printing.layoutPdf(onLayout: (_) async => doc.save());
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: KhataColors.mutedSlate),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
