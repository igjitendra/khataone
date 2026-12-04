import 'dart:io';

import 'package:flutter/material.dart';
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
  bool _moreExpanded = true;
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
                        const Divider(height: 18, color: Colors.black54),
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
                                  const SizedBox(height: 3),
                                  Text('Customer: ${inv.partyName}'),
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
                        const Divider(height: 18, color: Colors.black54),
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
                        const Divider(height: 10, color: Colors.black45),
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
                        const Divider(height: 14, color: Colors.black45),
                        Row(
                          children: [
                            Text(
                              'Total Qty: ${totalQty.toStringAsFixed(totalQty % 1 == 0 ? 0 : 1)}',
                            ),
                            const Spacer(),
                            const Text('Subtotal   '),
                            Text(inv.subtotal.toStringAsFixed(2)),
                          ],
                        ),
                        if (inv.taxTotal > 0) ...[
                          const SizedBox(height: 4),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              const Text('Tax   '),
                              Text(inv.taxTotal.toStringAsFixed(2)),
                            ],
                          ),
                        ],
                        const Divider(height: 16, color: Colors.black87),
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
                        const Divider(height: 16, color: Colors.black87),
                        Text(
                          formatAmountInWords(
                            inv.grandTotal,
                            currencyCode: biz.currencyCode,
                          ),
                          style: const TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 4),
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
                        const Divider(height: 18, color: Colors.black45),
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

          // More Actions Card
          Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  onTap: () => setState(() => _moreExpanded = !_moreExpanded),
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
                  trailing: Icon(
                    _moreExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                  ),
                ),
                if (_moreExpanded) ...[
                  const Divider(height: 1),
                  ListTile(
                    onTap: () => context.push('/invoice-templates', extra: inv),
                    leading: const Icon(
                      Icons.palette_outlined,
                      color: KhataColors.brandIndigo,
                    ),
                    title: Text(
                      s.isHi
                          ? 'A4 / A5 / थर्मल टेम्पलेट प्रीव्यू'
                          : 'Preview in A4 / A5 / 30 Templates',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    onTap: () async {
                      final dup = await ref
                          .read(khataDbProvider)
                          .duplicateInvoice(inv, biz);
                      ref.invalidate(invoicesProvider);
                      ref.invalidate(productsProvider);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Duplicated as ${dup.billNo}')),
                      );
                      context.push('/invoice-detail', extra: dup);
                    },
                    leading: const Icon(
                      Icons.copy_rounded,
                      color: KhataColors.brandIndigo,
                    ),
                    title: Text(
                      s.isHi ? 'डुप्लिकेट बिल बनाएँ' : 'Duplicate bill',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                  if (inv.docType == 'invoice' &&
                      inv.status != 'cancelled') ...[
                    const Divider(height: 1),
                    ListTile(
                      onTap: () =>
                          _showNoteDialog(biz, inv, isCreditNote: true),
                      leading: const Icon(
                        Icons.note_add_outlined,
                        color: KhataColors.emerald,
                      ),
                      title: Text(
                        s.isHi ? 'क्रेडिट नोट जारी करें' : 'Issue Credit Note',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      onTap: () =>
                          _showNoteDialog(biz, inv, isCreditNote: false),
                      leading: const Icon(
                        Icons.post_add_outlined,
                        color: KhataColors.amber,
                      ),
                      title: Text(
                        s.isHi ? 'डेबिट नोट जारी करें' : 'Issue Debit Note',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      onTap: () => _returnAndRestock(biz, inv),
                      leading: const Icon(
                        Icons.assignment_return_outlined,
                        color: KhataColors.amber,
                      ),
                      title: Text(
                        s.isHi ? 'वापसी व स्टॉक जोड़ें' : 'Return & Restock',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      onTap: () async {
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
                                style: FilledButton.styleFrom(
                                  backgroundColor: KhataColors.danger,
                                ),
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text('Cancel Bill'),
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
                        }
                      },
                      leading: const Icon(
                        Icons.cancel_outlined,
                        color: KhataColors.danger,
                      ),
                      title: Text(
                        s.isHi ? 'बिल रद्द करें (Cancel)' : 'Cancel bill',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: KhataColors.danger,
                        ),
                      ),
                    ),
                  ],
                  const Divider(height: 1),
                  ListTile(
                    onTap: () async {
                      await ref.read(khataDbProvider).deleteInvoice(inv.id);
                      ref.invalidate(invoicesProvider);
                      ref.invalidate(recycleBinProvider);
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('${inv.billNo} moved to Recycle bin'),
                          ),
                        );
                        Navigator.pop(context);
                      }
                    },
                    leading: const Icon(
                      Icons.delete_outline_rounded,
                      color: KhataColors.danger,
                    ),
                    title: Text(
                      s.isHi ? 'रीसायकल बिन में भेजें' : 'Move to Recycle bin',
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        color: KhataColors.danger,
                      ),
                    ),
                  ),
                ],
              ],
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

  Future<void> _showNoteDialog(
    BusinessProfile biz,
    InvoiceRecord inv, {
    required bool isCreditNote,
  }) async {
    final amtCtrl = TextEditingController(
      text: inv.grandTotal.toStringAsFixed(2),
    );
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isCreditNote ? 'Issue Credit Note' : 'Issue Debit Note'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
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
                labelText: 'Reason / Note (Optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              isCreditNote ? 'Issue Credit Note' : 'Issue Debit Note',
            ),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final amount = double.tryParse(amtCtrl.text.trim()) ?? 0.0;
    if (amount <= 0) return;
    final noteInv = await ref
        .read(khataDbProvider)
        .issueInvoiceNote(
          biz: biz,
          sourceInv: inv,
          isCreditNote: isCreditNote,
          amount: amount,
          reason: reasonCtrl.text.trim(),
        );
    ref.invalidate(invoicesProvider);
    ref.invalidate(partiesProvider);
    if (!mounted) return;
    setState(_refreshHistory);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${noteInv.billNo} issued for ${inv.billNo}')),
    );
  }

  Future<void> _returnAndRestock(BusinessProfile biz, InvoiceRecord inv) async {
    final prods = ref.read(productsProvider).valueOrNull ?? [];
    final returnLines = <CartLine>[];
    for (final it in inv.items) {
      final match = prods.where((p) => p.name == it.name).toList();
      if (match.isNotEmpty) {
        returnLines.add(CartLine(product: match.first, qty: it.qty));
      }
    }
    if (returnLines.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Matching products not found in stock.'),
          ),
        );
      }
      return;
    }
    await ref
        .read(khataDbProvider)
        .saveInvoice(
          biz: biz,
          docType: 'return',
          lines: returnLines,
          totals: CartTotals(
            lineTaxes: [
              for (final it in inv.items)
                ComputedLineTax(
                  taxableValue: it.lineTotal,
                  cgst: it.cgst,
                  sgst: it.sgst,
                  igst: it.igst,
                  cess: 0,
                  totalTax: it.cgst + it.sgst + it.igst,
                  lineTotal: it.lineTotal,
                ),
            ],
            subtotal: inv.subtotal,
            discountTotal: inv.discountTotal,
            cgstTotal: 0,
            sgstTotal: 0,
            igstTotal: 0,
            taxTotal: inv.taxTotal,
            roundOff: inv.roundOff,
            grandTotal: inv.grandTotal,
          ),
          partyId: inv.partyId,
          partyName: inv.partyName,
          paidAmount: inv.grandTotal,
          paymentModes: 'cash',
        );
    ref.invalidate(invoicesProvider);
    ref.invalidate(productsProvider);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Return recorded for ${inv.billNo} & stock restored.'),
        ),
      );
      Navigator.pop(context);
    }
  }
}
