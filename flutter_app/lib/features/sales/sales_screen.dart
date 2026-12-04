import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoicesAsync = ref.watch(invoicesProvider);

    return invoicesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (list) {
        final totalSales = list.fold(0.0, (sum, inv) => sum + inv.grandTotal);
        final totalDue = list.fold(0.0, (sum, inv) => sum + inv.dueAmount);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi
                                  ? 'कुल बिक्री (${list.length})'
                                  : 'Total Sales (${list.length})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$symbol${totalSales.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi ? 'कुल बकाया (Due)' : 'Total Due',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$symbol${totalDue.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: totalDue > 0
                                    ? KhataColors.accentCoral
                                    : KhataColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        s.isHi
                            ? 'अभी कोई बिल नहीं बना है।'
                            : 'No bills yet. Make your first sale in POS!',
                        style: const TextStyle(color: KhataColors.mutedSlate),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final inv = list[idx];
                        final dt = DateTime.fromMillisecondsSinceEpoch(
                          inv.createdAt,
                        );
                        final dateStr = DateFormat('dd MMM, hh:mm a')
                            .format(dt);
                        final statusColor = inv.status == 'paid'
                            ? KhataColors.emerald
                            : (inv.status == 'partial'
                                  ? KhataColors.amber
                                  : KhataColors.danger);

                        return Card(
                          child: ListTile(
                            onTap: () =>
                                _showInvoiceDetail(context, ref, symbol, inv),
                            title: Row(
                              children: [
                                Text(
                                  inv.billNo,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    inv.status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              '${inv.partyName} • $dateStr • ${inv.paymentModes.toUpperCase()}',
                            ),
                            trailing: Text(
                              '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  void _showInvoiceDetail(
    BuildContext context,
    WidgetRef ref,
    String symbol,
    InvoiceRecord inv,
  ) {
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${inv.billNo} — ${inv.partyName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const Divider(),
            for (final item in inv.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.name} (${item.qty} ${item.unit} x $symbol${item.unitPrice})',
                      ),
                    ),
                    Text(
                      '$symbol${item.lineTotal.toStringAsFixed(2)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            const Divider(),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Tax'),
                Text('$symbol${inv.taxTotal.toStringAsFixed(2)}'),
              ],
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Grand Total',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                ),
                Text(
                  '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () async {
                      final b = await ref.read(businessProvider.future);
                      final cfg = await ref.read(
                        invoiceTemplateProvider.future,
                      );
                      await InvoicePdfBuilder.printOrSave(
                        biz: b,
                        inv: inv,
                        cfg: cfg,
                      );
                    },
                    icon: const Icon(Icons.print_outlined, size: 18),
                    label: const Text('Print / PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () async {
                      final b = await ref.read(businessProvider.future);
                      final cfg = await ref.read(
                        invoiceTemplateProvider.future,
                      );
                      final bytes = await InvoicePdfBuilder.buildPdf(
                        biz: b,
                        inv: inv,
                        cfg: cfg,
                      );
                      final dir = await getTemporaryDirectory();
                      final file = File(p.join(dir.path, '${inv.billNo}.pdf'));
                      await file.writeAsBytes(bytes);
                      await Share.shareXFiles([
                        XFile(file.path),
                      ], text: '${inv.billNo} - ${b.name}');
                    },
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Share PDF'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.outlined(
                  tooltip: 'Choose Invoice Template',
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/invoice-templates');
                  },
                  icon: const Icon(Icons.palette_outlined),
                ),
              ],
            ),
            if (inv.docType == 'invoice') ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final biz = await ref.read(businessProvider.future);
                        final prods =
                            ref.read(productsProvider).valueOrNull ?? [];
                        final returnLines = <CartLine>[];
                        for (final it in inv.items) {
                          final match = prods
                              .where((p) => p.name == it.name)
                              .toList();
                          if (match.isNotEmpty) {
                            returnLines.add(
                              CartLine(product: match.first, qty: it.qty),
                            );
                          }
                        }
                        if (returnLines.isEmpty) return;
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
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Return recorded for ${inv.billNo} & stock restored.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.assignment_return_outlined),
                      label: const Text('Return & Restock'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
