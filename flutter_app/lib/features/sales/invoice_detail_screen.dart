import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Bill / Receipt Detail Screen (`< KHZ-0001`).
class InvoiceDetailScreen extends ConsumerStatefulWidget {
  final InvoiceRecord invoice;
  const InvoiceDetailScreen({super.key, required this.invoice});

  @override
  ConsumerState<InvoiceDetailScreen> createState() =>
      _InvoiceDetailScreenState();
}

class _InvoiceDetailScreenState extends ConsumerState<InvoiceDetailScreen> {
  bool _sharing = false;
  late Future<List<InvoiceHistoryEvent>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  void _refreshHistory() {
    _historyFuture = ref
        .read(khataDbProvider)
        .loadInvoiceHistory(widget.invoice);
  }

  Future<void> _sharePdf(
    BusinessProfile biz,
    InvoiceRecord inv,
    InvoiceTemplateConfig cfg,
  ) async {
    setState(() => _sharing = true);
    try {
      final bytes = await InvoicePdfBuilder.buildPdf(
        biz: biz,
        inv: inv,
        cfg: cfg,
      );
      final dir = await getTemporaryDirectory();
      final file = File(p.join(dir.path, '${inv.billNo}.pdf'));
      await file.writeAsBytes(bytes);
      await Share.shareXFiles([
        XFile(file.path),
      ], text: '${inv.billNo} - ${biz.name}');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final invoicesList = ref.watch(invoicesProvider).valueOrNull ?? const [];
    final inv =
        invoicesList.where((e) => e.id == widget.invoice.id).firstOrNull ??
        widget.invoice;
    final biz =
        ref.watch(businessProvider).valueOrNull ??
        const BusinessProfile(id: 'local', name: 'My Shop');
    final cfg =
        ref.watch(invoiceTemplateProvider).valueOrNull ??
        const InvoiceTemplateConfig();
    final symbol = biz.currencySymbol;
    final dt = DateTime.fromMillisecondsSinceEpoch(inv.createdAt);
    final dateShort = DateFormat('dd/MM/yy').format(dt);
    final timeStr = DateFormat('h:mm a').format(dt).toLowerCase();
    final totalQty = inv.items.fold<double>(0, (a, b) => a + b.qty);
    final cgstSum = inv.items.fold<double>(0, (a, b) => a + b.cgst);
    final sgstSum = inv.items.fold<double>(0, (a, b) => a + b.sgst);
    final igstSum = inv.items.fold<double>(0, (a, b) => a + b.igst);
    final taxRates = {
      for (final it in inv.items)
        if (it.taxRate > 0) it.taxRate,
    };
    final halfRateLabel = taxRates.length == 1
        ? ' ${_fmtPct(taxRates.first / 2)}%'
        : '';
    final fullRateLabel = taxRates.length == 1
        ? ' ${_fmtPct(taxRates.first)}%'
        : '';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasLogo = biz.logoPath.isNotEmpty && File(biz.logoPath).existsSync();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          inv.billNo,
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/invoice-templates', extra: inv),
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: Text(s.isHi ? 'A4 / प्रीव्यू' : 'A4 / Preview'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Receipt Paper Card
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? KhataColors.darkBorder
                    : KhataColors.lightBorder,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: Center(
                      child: Transform.rotate(
                        angle: -0.48,
                        child: Text(
                          'KHATAONE',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 3,
                            color: Colors.black.withOpacity(0.045),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(18),
                  child: DefaultTextStyle(
                    style: const TextStyle(color: Colors.black87, fontSize: 13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (hasLogo) ...[
                          Center(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: Image.file(
                                File(biz.logoPath),
                                width: 48,
                                height: 48,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          biz.name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (biz.phone.isNotEmpty)
                          Text(
                            'Ph: ${biz.phone}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Colors.black54,
                            ),
                          ),
                        if (biz.gstin.isNotEmpty)
                          Text(
                            'GSTIN: ${biz.gstin}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Colors.black54,
                            ),
                          ),
                        const SizedBox(height: 4),
                        Text(
                          inv.docType == 'estimate'
                              ? 'ESTIMATE'
                              : (inv.docType == 'challan'
                                    ? 'DELIVERY CHALLAN'
                                    : (inv.docType == 'return'
                                          ? 'CREDIT NOTE / RETURN'
                                          : 'TAX INVOICE')),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13.5,
                          ),
                        ),
                        const _ReceiptDashedDivider(verticalSpace: 14),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('Bill No: ${inv.billNo}'),
                                  const SizedBox(height: 3),
                                  Text('Time: $timeStr'),
                                  if (inv.partyName.isNotEmpty &&
                                      inv.partyName != 'Walk-in Customer') ...[
                                    const SizedBox(height: 3),
                                    Text('Customer: ${inv.partyName}'),
                                  ],
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text('Date: $dateShort'),
                                const SizedBox(height: 3),
                                Text('Items: ${inv.items.length}'),
                              ],
                            ),
                          ],
                        ),
                        if (biz.taxMode == TaxMode.indiaGst) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Reverse charge: No',
                            style: TextStyle(
                              fontSize: 12.5,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                        const Divider(
                          height: 16,
                          thickness: 1,
                          color: Colors.black87,
                        ),
                        const Row(
                          children: [
                            Expanded(
                              flex: 5,
                              child: Text(
                                'Item',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                'Qty',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Text(
                                'Amount',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                          ],
                        ),
                        const Divider(
                          height: 10,
                          thickness: 1,
                          color: Colors.black87,
                        ),
                        for (final it in inv.items)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(flex: 5, child: Text(it.name)),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    it.qty.toStringAsFixed(
                                      it.qty % 1 == 0 ? 0 : 1,
                                    ),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                Expanded(
                                  flex: 3,
                                  child: Text(
                                    it.lineTotal.toStringAsFixed(2),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        const _ReceiptDashedDivider(verticalSpace: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                'Total Qty: ${totalQty.toStringAsFixed(totalQty % 1 == 0 ? 0 : 1)}',
                                style: const TextStyle(color: Colors.black54),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 6,
                              child: Column(
                                children: [
                                  _ReceiptSummaryLine(
                                    label: inv.taxTotal > 0
                                        ? 'Taxable value'
                                        : 'Subtotal',
                                    value: inv.subtotal.toStringAsFixed(2),
                                  ),
                                  if (inv.taxTotal > 0) ...[
                                    if (cgstSum > 0)
                                      _ReceiptSummaryLine(
                                        label: 'CGST$halfRateLabel',
                                        value: cgstSum.toStringAsFixed(2),
                                      ),
                                    if (sgstSum > 0)
                                      _ReceiptSummaryLine(
                                        label: 'SGST$halfRateLabel',
                                        value: sgstSum.toStringAsFixed(2),
                                      ),
                                    if (igstSum > 0)
                                      _ReceiptSummaryLine(
                                        label: 'IGST$fullRateLabel',
                                        value: igstSum.toStringAsFixed(2),
                                      ),
                                    if (cgstSum == 0 &&
                                        sgstSum == 0 &&
                                        igstSum == 0)
                                      _ReceiptSummaryLine(
                                        label: 'Tax',
                                        value: inv.taxTotal.toStringAsFixed(2),
                                      ),
                                  ],
                                  if (inv.discountTotal > 0)
                                    _ReceiptSummaryLine(
                                      label: 'Discount',
                                      value:
                                          '-${inv.discountTotal.toStringAsFixed(2)}',
                                    ),
                                  if (inv.roundOff.abs() > 0.001)
                                    _ReceiptSummaryLine(
                                      label: 'Round off',
                                      value:
                                          '${inv.roundOff >= 0 ? '+' : ''}${inv.roundOff.toStringAsFixed(2)}',
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const Divider(
                          height: 16,
                          thickness: 1.2,
                          color: Colors.black87,
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Grand Total',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        const Divider(
                          height: 16,
                          thickness: 1.2,
                          color: Colors.black87,
                        ),
                        Text(
                          formatAmountInWords(
                            inv.grandTotal,
                            currencyCode: biz.currencyCode,
                          ),
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Paid by'),
                            Text(
                              inv.status == 'cancelled'
                                  ? 'CANCELLED'
                                  : formatPaymentLabel(inv.paymentModes),
                              style: TextStyle(
                                fontWeight: inv.status == 'cancelled'
                                    ? FontWeight.w800
                                    : FontWeight.w500,
                                color: inv.status == 'cancelled'
                                    ? KhataColors.danger
                                    : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                        const _ReceiptDashedDivider(verticalSpace: 16),
                        Text(
                          cfg.footerNote,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Powered by KhataOne',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 10, color: Colors.black38),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // `••• More actions` Pill Card (opens Khazana-style bottom sheet)
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              onTap: () => _openMoreActionsSheet(context, biz, inv),
              leading: CircleAvatar(
                radius: 17,
                backgroundColor: KhataColors.softIndigo(isDark),
                child: const Icon(
                  Icons.more_horiz_rounded,
                  size: 19,
                  color: KhataColors.brandIndigo,
                ),
              ),
              title: Text(
                s.isHi ? 'और विकल्प (More actions)' : 'More actions',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              trailing: const Icon(Icons.keyboard_arrow_up_rounded),
            ),
          ),
          const SizedBox(height: 16),

          // History Section
          Text(
            s.isHi ? 'इतिहास (History)' : 'History',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: KhataColors.mutedSlate,
            ),
          ),
          const SizedBox(height: 8),
          FutureBuilder<List<InvoiceHistoryEvent>>(
            future: _historyFuture,
            builder: (context, snap) {
              final events =
                  snap.data ??
                  [
                    InvoiceHistoryEvent(
                      id: 'added_${inv.id}',
                      title: 'Added',
                      actor: biz.ownerName.isNotEmpty ? biz.ownerName : 'Owner',
                      kind: 'added',
                      amount: inv.grandTotal,
                      timestamp: inv.createdAt,
                    ),
                  ];
              return Card(
                margin: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (int i = 0; i < events.length; i++) ...[
                      if (i > 0) const Divider(height: 1),
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: events[i].kind == 'cancelled'
                              ? KhataColors.softCoral(isDark)
                              : KhataColors.softEmerald(isDark),
                          child: Icon(
                            events[i].kind == 'cancelled'
                                ? Icons.cancel_outlined
                                : (events[i].kind == 'credit' ||
                                          events[i].kind == 'debit'
                                      ? Icons.note_alt_outlined
                                      : Icons.add),
                            color: events[i].kind == 'cancelled'
                                ? KhataColors.danger
                                : KhataColors.emerald,
                          ),
                        ),
                        title: Text(
                          events[i].title,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${events[i].kind == 'added' && biz.ownerName.isNotEmpty ? biz.ownerName : events[i].actor} • ${DateFormat('MMM d, yyyy, h:mm a').format(DateTime.fromMillisecondsSinceEpoch(events[i].timestamp))}${events[i].note.isNotEmpty ? '\n${events[i].note}' : ''}',
                        ),
                        trailing: Text(
                          '$symbol${events[i].amount.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _sharing ? null : () => _sharePdf(biz, inv, cfg),
                  icon: const Icon(Icons.share_outlined),
                  label: Text(
                    _sharing
                        ? '...'
                        : (s.isHi ? 'रसीद शेयर करें' : 'Share receipt'),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: () => InvoicePdfBuilder.printOrSave(
                    biz: biz,
                    inv: inv,
                    cfg: cfg,
                  ),
                  icon: const Icon(Icons.print_outlined),
                  label: Text(
                    s.isHi ? 'प्रिंट' : 'Print',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmtPct(double v) =>
      v % 1 == 0 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  Future<void> _openMoreActionsSheet(
    BuildContext context,
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? KhataColors.darkCard : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => DraggableScrollableSheet(
        initialChildSize: 0.78,
        minChildSize: 0.5,
        maxChildSize: 0.94,
        expand: false,
        builder: (_, scrollCtrl) => Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : const Color(0xFFD5D9E4),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'More actions',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(sheetCtx),
                    customBorder: const CircleBorder(),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withOpacity(0.1)
                            : const Color(0xFFEBEEF5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, size: 19),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: scrollCtrl,
                padding: EdgeInsets.fromLTRB(
                  16,
                  0,
                  16,
                  18 + MediaQuery.of(context).padding.bottom,
                ),
                children: [
                  _MoreActionRow(
                    icon: Icons.description_outlined,
                    label: 'Print on A4 / A5',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      context.push('/invoice-templates', extra: inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.inventory_2_outlined,
                    label: 'Print parcel kit',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _handlePrintParcelKit(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.copy_all_outlined,
                    label: 'Duplicate bill',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _handleDuplicateBill(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.send_outlined,
                    label: 'Send bill link',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _handleSendBillLink(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.undo_rounded,
                    label: 'Return or exchange',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _showReturnOrExchangeSheet(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.note_outlined,
                    label: 'Credit / debit note',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _showCreditDebitNoteSheet(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.repeat_rounded,
                    label: 'Repeat this bill',
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _handleRepeatBill(biz, inv);
                    },
                  ),
                  _MoreActionRow(
                    icon: Icons.edit_outlined,
                    label: 'Correct this invoice',
                    showDivider: false,
                    onTap: inv.status == 'cancelled'
                        ? null
                        : () {
                            Navigator.pop(sheetCtx);
                            _showCorrectInvoiceSheet(biz, inv);
                          },
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Divider(height: 1),
                  ),
                  _MoreActionRow(
                    icon: Icons.block_outlined,
                    label: inv.status == 'cancelled'
                        ? 'Invoice already cancelled'
                        : 'Cancel invoice',
                    destructive: true,
                    onTap: inv.status == 'cancelled'
                        ? null
                        : () {
                            Navigator.pop(sheetCtx);
                            _handleCancelInvoice(inv);
                          },
                  ),
                  _MoreActionRow(
                    icon: Icons.delete_outline,
                    label: 'Delete bill',
                    destructive: true,
                    showDivider: false,
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      _handleDeleteBill(inv);
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePrintParcelKit(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final parties = ref.read(partiesProvider).valueOrNull ?? [];
    final party = inv.partyId == null
        ? null
        : parties.where((p) => p.id == inv.partyId).firstOrNull;
    final noteCtrl = TextEditingController();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Print parcel kit'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Generates a 100% offline shipping slip & packing summary for ${inv.billNo} (${inv.partyName}).',
              style: const TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Handling / Courier Note (optional)',
                hintText: 'e.g. Fragile, Handle with care',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.print_outlined, size: 17),
            label: const Text('Print Slip'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await InvoicePdfBuilder.printParcelKit(
        biz: biz,
        inv: inv,
        party: party,
        note: noteCtrl.text,
      );
    }
    noteCtrl.dispose();
  }

  Future<void> _handleDuplicateBill(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final dup = await ref.read(khataDbProvider).duplicateInvoice(inv, biz);
    ref.invalidate(invoicesProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(partiesProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Duplicated ${inv.billNo} as ${dup.billNo}')),
    );
    context.push('/invoice-detail', extra: dup);
  }

  Future<void> _handleSendBillLink(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final sym = biz.currencySymbol;
    final dtStr = DateFormat('dd MMM yyyy, h:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt));
    final buf = StringBuffer()
      ..writeln('*${biz.name}* — ${inv.billNo}')
      ..writeln('Date: $dtStr')
      ..writeln('Customer: ${inv.partyName}')
      ..writeln('----------------');
    for (final it in inv.items) {
      final q = it.qty % 1 == 0
          ? it.qty.toInt().toString()
          : it.qty.toStringAsFixed(1);
      buf.writeln('${it.name} × $q = $sym${it.lineTotal.toStringAsFixed(2)}');
    }
    buf.writeln('----------------');
    buf.writeln('*Grand Total: $sym${inv.grandTotal.toStringAsFixed(2)}*');
    buf.writeln('Payment: ${formatPaymentLabel(inv.paymentModes)}');
    if (biz.upiId.isNotEmpty) {
      final upiUrl = ref
          .read(khataDbProvider)
          .native
          .buildUpiQr(biz.upiId, biz.name, inv.grandTotal, inv.billNo);
      buf.writeln('\nPay via UPI: $upiUrl');
    }

    await Clipboard.setData(ClipboardData(text: buf.toString()));
    await Share.share(buf.toString(), subject: '${inv.billNo} — ${biz.name}');
  }

  Future<void> _handleRepeatBill(BusinessProfile biz, InvoiceRecord inv) async {
    final products = ref.read(productsProvider).valueOrNull ?? [];
    final parties = ref.read(partiesProvider).valueOrNull ?? [];

    final lines = <CartLine>[];
    final extraCharges = <AdditionalCharge>[];
    for (final it in inv.items) {
      if (it.productId.isEmpty && it.unit == 'chg') {
        extraCharges.add(
          AdditionalCharge(
            id: '${DateTime.now().microsecondsSinceEpoch}_${it.name}',
            label: it.name,
            amount: it.lineTotal,
          ),
        );
        continue;
      }
      final match = products.where(
        (pr) =>
            (it.productId.isNotEmpty && pr.id == it.productId) ||
            pr.name == it.name,
      );
      final prod =
          match.firstOrNull ??
          ProductItem(
            id: it.productId.isNotEmpty
                ? it.productId
                : 'repeat_${it.name.hashCode}',
            businessId: biz.id,
            name: it.name,
            hsnCode: it.hsnCode,
            unit: it.unit,
            sellPrice: it.unitPrice,
            taxRate: it.taxRate,
          );
      lines.add(
        CartLine(
          product: prod,
          qty: it.qty,
          overridePrice: it.unitPrice,
          discountAmount: it.discountAmount,
        ),
      );
    }

    if (lines.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No billable items found to repeat.')),
        );
      }
      return;
    }

    final party = inv.partyId == null
        ? null
        : parties.where((pt) => pt.id == inv.partyId).firstOrNull;

    ref
        .read(cartProvider.notifier)
        .restoreCart(
          CartState(
            lines: lines,
            extraCharges: extraCharges,
            billDiscount: inv.discountTotal,
            selectedCustomer: party,
            docType: inv.docType == 'challan' || inv.docType == 'estimate'
                ? inv.docType
                : 'invoice',
          ),
        );

    if (!mounted) return;
    context.push('/cart');
  }

  Future<void> _showReturnOrExchangeSheet(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final products = ref.read(productsProvider).valueOrNull ?? [];
    final qtys = <int, double>{
      for (int i = 0; i < inv.items.length; i++)
        if (inv.items[i].unit != 'chg') i: inv.items[i].qty,
    };
    var openExchangeCart = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            18 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Return or exchange (${inv.billNo})',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Select quantities to return & restore to inventory:',
                style: TextStyle(fontSize: 13, color: KhataColors.mutedSlate),
              ),
              const SizedBox(height: 12),
              for (int i = 0; i < inv.items.length; i++)
                if (inv.items[i].unit != 'chg')
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                inv.items[i].name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                'Billed: ${inv.items[i].qty} ${inv.items[i].unit} @ ${biz.currencySymbol}${inv.items[i].unitPrice.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: (qtys[i] ?? 0) <= 0
                              ? null
                              : () => setSheet(
                                  () => qtys[i] = (qtys[i]! - 1).clamp(
                                    0,
                                    inv.items[i].qty,
                                  ),
                                ),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          (qtys[i] ?? 0).toStringAsFixed(
                            (qtys[i] ?? 0) % 1 == 0 ? 0 : 1,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          onPressed: (qtys[i] ?? 0) >= inv.items[i].qty
                              ? null
                              : () => setSheet(
                                  () => qtys[i] = (qtys[i]! + 1).clamp(
                                    0,
                                    inv.items[i].qty,
                                  ),
                                ),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Open Cart for Exchange after return'),
                value: openExchangeCart,
                onChanged: (v) => setSheet(() => openExchangeCart = v),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final returnLines = <CartLine>[];
                  final lineTaxes = <ComputedLineTax>[];
                  double retTotal = 0;
                  for (final entry in qtys.entries) {
                    if (entry.value <= 0) continue;
                    final it = inv.items[entry.key];
                    final match = products.where(
                      (pr) =>
                          (it.productId.isNotEmpty && pr.id == it.productId) ||
                          pr.name == it.name,
                    );
                    final prod =
                        match.firstOrNull ??
                        ProductItem(
                          id: it.productId,
                          businessId: biz.id,
                          name: it.name,
                          unit: it.unit,
                          sellPrice: it.unitPrice,
                          taxRate: it.taxRate,
                        );
                    final lineAmt = it.unitPrice * entry.value;
                    retTotal += lineAmt;
                    returnLines.add(
                      CartLine(
                        product: prod,
                        qty: entry.value,
                        overridePrice: it.unitPrice,
                      ),
                    );
                    lineTaxes.add(
                      ComputedLineTax(
                        taxableValue: lineAmt,
                        cgst: 0,
                        sgst: 0,
                        igst: 0,
                        cess: 0,
                        totalTax: 0,
                        lineTotal: lineAmt,
                      ),
                    );
                  }
                  if (returnLines.isEmpty) {
                    Navigator.pop(ctx);
                    return;
                  }
                  final retInv = await ref
                      .read(khataDbProvider)
                      .saveInvoice(
                        biz: biz,
                        docType: 'return',
                        lines: returnLines,
                        totals: CartTotals(
                          lineTaxes: lineTaxes,
                          subtotal: retTotal,
                          discountTotal: 0,
                          cgstTotal: 0,
                          sgstTotal: 0,
                          igstTotal: 0,
                          taxTotal: 0,
                          roundOff: 0,
                          grandTotal: retTotal,
                        ),
                        partyId: inv.partyId,
                        partyName: inv.partyName,
                        paidAmount: retTotal,
                        paymentModes: 'cash',
                      );
                  await ref
                      .read(khataDbProvider)
                      .appendInvoiceHistory(
                        inv,
                        title: 'Returned (${retInv.billNo})',
                        kind: 'returned',
                        amount: retTotal,
                      );
                  ref.invalidate(invoicesProvider);
                  ref.invalidate(productsProvider);
                  ref.invalidate(partiesProvider);
                  if (mounted) setState(_refreshHistory);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Return ${retInv.billNo} recorded & stock restored.',
                      ),
                    ),
                  );
                  if (openExchangeCart) {
                    ref.read(cartProvider.notifier).clear();
                    context.push('/cart');
                  }
                },
                child: const Text('Confirm Return & Restock'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCreditDebitNoteSheet(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    var isCreditNote = true;
    final amtCtrl = TextEditingController(
      text: inv.grandTotal.toStringAsFixed(2),
    );
    final reasonCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            18 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Credit / debit note',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: true, label: Text('Credit Note')),
                  ButtonSegment(value: false, label: Text('Debit Note')),
                ],
                selected: {isCreditNote},
                onSelectionChanged: (v) =>
                    setSheet(() => isCreditNote = v.first),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: 'Amount (${biz.currencySymbol})',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: reasonCtrl,
                decoration: const InputDecoration(
                  labelText: 'Reason / Note (optional)',
                  hintText: 'e.g. Rate difference or extra delivery charge',
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  final amt = double.tryParse(amtCtrl.text.trim()) ?? 0;
                  if (amt <= 0) return;
                  final created = await ref
                      .read(khataDbProvider)
                      .issueInvoiceNote(
                        biz: biz,
                        sourceInv: inv,
                        isCreditNote: isCreditNote,
                        amount: amt,
                        reason: reasonCtrl.text.trim(),
                      );
                  ref.invalidate(invoicesProvider);
                  ref.invalidate(partiesProvider);
                  if (mounted) setState(_refreshHistory);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        '${created.billNo} (${isCreditNote ? 'Credit Note' : 'Debit Note'}) saved.',
                      ),
                    ),
                  );
                },
                child: Text(
                  isCreditNote ? 'Issue Credit Note' : 'Issue Debit Note',
                ),
              ),
            ],
          ),
        ),
      ),
    );
    amtCtrl.dispose();
    reasonCtrl.dispose();
  }

  Future<void> _showCorrectInvoiceSheet(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final parties = ref.read(partiesProvider).valueOrNull ?? [];
    var partyId = inv.partyId;
    var partyName = inv.partyName;
    var payMode = inv.paymentModes;
    final discountCtrl = TextEditingController(
      text: inv.discountTotal > 0 ? inv.discountTotal.toStringAsFixed(2) : '',
    );
    final editableLines = inv.items
        .map(
          (e) => InvoiceLineRecord(
            productId: e.productId,
            name: e.name,
            hsnCode: e.hsnCode,
            unit: e.unit,
            qty: e.qty,
            unitPrice: e.unitPrice,
            discountAmount: e.discountAmount,
            taxRate: e.taxRate,
            cgst: e.cgst,
            sgst: e.sgst,
            igst: e.igst,
            lineTotal: e.lineTotal,
          ),
        )
        .toList();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            18 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Correct ${inv.billNo}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  value: parties.any((p) => p.id == partyId) ? partyId : null,
                  decoration: const InputDecoration(labelText: 'Customer'),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('Walk-in Customer'),
                    ),
                    for (final pt in parties.where((p) => p.kind == 'customer'))
                      DropdownMenuItem<String?>(
                        value: pt.id,
                        child: Text(pt.name),
                      ),
                  ],
                  onChanged: (v) {
                    setSheet(() {
                      partyId = v;
                      partyName = v == null
                          ? 'Walk-in Customer'
                          : parties.firstWhere((p) => p.id == v).name;
                    });
                  },
                ),
                const SizedBox(height: 12),
                for (int i = 0; i < editableLines.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            editableLines[i].name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        IconButton(
                          onPressed: editableLines[i].qty <= 1
                              ? null
                              : () => setSheet(() {
                                  final old = editableLines[i];
                                  final nq = old.qty - 1;
                                  editableLines[i] = InvoiceLineRecord(
                                    productId: old.productId,
                                    name: old.name,
                                    hsnCode: old.hsnCode,
                                    unit: old.unit,
                                    qty: nq,
                                    unitPrice: old.unitPrice,
                                    discountAmount: old.discountAmount,
                                    taxRate: old.taxRate,
                                    lineTotal: nq * old.unitPrice,
                                  );
                                }),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        Text(
                          editableLines[i].qty.toStringAsFixed(
                            editableLines[i].qty % 1 == 0 ? 0 : 1,
                          ),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        IconButton(
                          onPressed: () => setSheet(() {
                            final old = editableLines[i];
                            final nq = old.qty + 1;
                            editableLines[i] = InvoiceLineRecord(
                              productId: old.productId,
                              name: old.name,
                              hsnCode: old.hsnCode,
                              unit: old.unit,
                              qty: nq,
                              unitPrice: old.unitPrice,
                              discountAmount: old.discountAmount,
                              taxRate: old.taxRate,
                              lineTotal: nq * old.unitPrice,
                            );
                          }),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 8),
                TextField(
                  controller: discountCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Bill Discount (${biz.currencySymbol})',
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final entry in const [
                      ('cash', 'Cash'),
                      ('card', 'Card'),
                      ('upi', 'QR Pay'),
                      ('bank', 'Transfer'),
                      ('due', 'Pay Later'),
                    ])
                      ChoiceChip(
                        label: Text(entry.$2),
                        selected: payMode == entry.$1,
                        onSelected: (_) => setSheet(() => payMode = entry.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () async {
                    final disc =
                        double.tryParse(discountCtrl.text.trim()) ?? 0.0;
                    await ref
                        .read(khataDbProvider)
                        .correctInvoice(
                          original: inv,
                          updatedItems: editableLines,
                          partyId: partyId,
                          partyName: partyName,
                          paymentModes: payMode,
                          discountTotal: disc,
                          markPaid: payMode != 'due',
                        );
                    ref.invalidate(invoicesProvider);
                    ref.invalidate(productsProvider);
                    ref.invalidate(partiesProvider);
                    if (mounted) setState(_refreshHistory);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('${inv.billNo} updated.')),
                      );
                    }
                  },
                  child: const Text('Save Corrections'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    discountCtrl.dispose();
  }

  Future<void> _handleCancelInvoice(InvoiceRecord inv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Cancel ${inv.billNo}?'),
        content: const Text(
          'This reverses customer balance due and restores product stock.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KhataColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Invoice'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(khataDbProvider).cancelInvoice(inv);
    ref.invalidate(invoicesProvider);
    ref.invalidate(productsProvider);
    ref.invalidate(partiesProvider);
    if (mounted) {
      setState(_refreshHistory);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('${inv.billNo} cancelled.')));
    }
  }

  Future<void> _handleDeleteBill(InvoiceRecord inv) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete ${inv.billNo}?'),
        content: const Text(
          'This bill will be moved to Recycle bin (can be restored from Manage → Recycle bin).',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: KhataColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete Bill'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(khataDbProvider).deleteInvoice(inv.id);
    ref.invalidate(invoicesProvider);
    ref.invalidate(recycleBinProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${inv.billNo} moved to Recycle bin')),
      );
      Navigator.pop(context);
    }
  }
}

class _MoreActionRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool destructive;
  final bool showDivider;
  final VoidCallback? onTap;

  const _MoreActionRow({
    required this.icon,
    required this.label,
    this.destructive = false,
    this.showDivider = true,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = destructive
        ? const Color(0xFFD94136)
        : (isDark ? Colors.white : const Color(0xFF151923));
    final badgeBg = destructive
        ? const Color(0xFFFDECEB)
        : (isDark
              ? KhataColors.brandIndigo.withOpacity(0.2)
              : const Color(0xFFEBEDFC));
    final iconColor = destructive
        ? const Color(0xFFD94136)
        : KhataColors.brandIndigo;

    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconColor, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: onTap == null ? fg.withOpacity(0.45) : fg,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 58,
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : const Color(0xFFF1F2F7),
          ),
      ],
    );
  }
}

class _ReceiptDashedDivider extends StatelessWidget {
  final double verticalSpace;
  const _ReceiptDashedDivider({this.verticalSpace = 14});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: verticalSpace / 2),
      child: LayoutBuilder(
        builder: (_, constraints) {
          const dashWidth = 4.0;
          const dashGap = 3.0;
          final count = (constraints.maxWidth / (dashWidth + dashGap))
              .floor()
              .clamp(8, 120);
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(
              count,
              (_) =>
                  Container(width: dashWidth, height: 1, color: Colors.black26),
            ),
          );
        },
      ),
    );
  }
}

class _ReceiptSummaryLine extends StatelessWidget {
  final String label;
  final String value;
  const _ReceiptSummaryLine({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: Colors.black87),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}
