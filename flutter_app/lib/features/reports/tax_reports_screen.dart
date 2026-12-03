import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline GST / VAT / ZATCA Tax Reports, Slab Breakdown, HSN Summary & CSV Export.
class TaxReportsScreen extends ConsumerWidget {
  const TaxReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoicesAsync = ref.watch(invoicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'टैक्स, GST व ZATCA रिपोर्ट' : 'Tax, GST & ZATCA Reports',
        ),
        actions: [
          IconButton(
            tooltip: 'Export GST CSV',
            icon: const Icon(Icons.download),
            onPressed: biz == null
                ? null
                : () async {
                    final path = await ref
                        .read(khataDbProvider)
                        .exportGstReportCsv(biz.id);
                    await Share.shareXFiles([
                      XFile(path),
                    ], text: 'KhataOne GST / Tax Report');
                  },
          ),
        ],
      ),
      body: invoicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (allInvoices) {
          final invoices = allInvoices
              .where((i) => i.docType == 'invoice')
              .toList();

          final slabs = <double, TaxSlabSummary>{};
          final hsns = <String, HsnSummaryRow>{};
          double totalTaxable = 0;
          double totalTax = 0;
          double totalSales = 0;

          for (final inv in invoices) {
            totalSales += inv.grandTotal;
            totalTax += inv.taxTotal;
            totalTaxable += inv.subtotal;

            for (final item in inv.items) {
              final slab = slabs.putIfAbsent(
                item.taxRate,
                () => TaxSlabSummary(item.taxRate),
              );
              final itemTax = item.cgst + item.sgst + item.igst;
              final itemTaxable = item.lineTotal - itemTax;
              slab.taxableValue += itemTaxable;
              slab.cgst += item.cgst;
              slab.sgst += item.sgst;
              slab.igst += item.igst;

              final hsnKey = item.hsnCode.trim().isEmpty
                  ? 'N/A'
                  : item.hsnCode.trim();
              final hsn = hsns.putIfAbsent(hsnKey, () => HsnSummaryRow(hsnKey));
              hsn.qty += item.qty;
              hsn.taxableValue += itemTaxable;
              hsn.totalTax += itemTax;
            }
          }

          final sortedSlabs = slabs.values.toList()
            ..sort((a, b) => a.rate.compareTo(b.rate));
          final sortedHsns = hsns.values.toList()
            ..sort((a, b) => b.taxableValue.compareTo(a.taxableValue));

          final zatcaQr = (biz != null && biz.taxMode == TaxMode.saudiZatca)
              ? ref
                    .read(khataDbProvider)
                    .generateZatcaQrPayload(
                      sellerName: biz.name,
                      vatNumber: biz.gstin.isEmpty
                          ? '300000000000003'
                          : biz.gstin,
                      isoTimestamp: DateTime.now().toUtc().toIso8601String(),
                      total: totalSales,
                      vatTotal: totalTax,
                    )
              : null;

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // Overview Card
              Card(
                color: KhataColors.brandNavy,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi
                                  ? 'कुल कर योग्य बिक्री (Taxable)'
                                  : 'Total Taxable Value',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '$symbol${totalTaxable.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              s.isHi
                                  ? 'कुल टैक्स (GST / VAT)'
                                  : 'Total Output Tax',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.8),
                                fontSize: 12,
                              ),
                            ),
                            Text(
                              '$symbol${totalTax.toStringAsFixed(2)}',
                              style: const TextStyle(
                                color: KhataColors.emeraldBright,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // Slab-wise Table
              Text(
                s.isHi
                    ? 'टैक्स स्लैब सारांश (GSTR-1 / 3B)'
                    : 'Tax Slab Breakdown (GSTR-1 / 3B)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (sortedSlabs.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No billed tax entries yet.'),
                  ),
                )
              else
                for (final sl in sortedSlabs)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          '${sl.rate.toStringAsFixed(0)}% GST / Tax',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Taxable: $symbol${sl.taxableValue.toStringAsFixed(2)} • '
                          'CGST: $symbol${sl.cgst.toStringAsFixed(2)} • '
                          'SGST: $symbol${sl.sgst.toStringAsFixed(2)} • '
                          'IGST: $symbol${sl.igst.toStringAsFixed(2)}',
                        ),
                        trailing: Text(
                          '$symbol${sl.totalTax.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),

              const SizedBox(height: 14),

              // HSN Summary
              Text(
                s.isHi ? 'HSN सारांश' : 'HSN / SAC Summary',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              if (sortedHsns.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No HSN data yet.'),
                  ),
                )
              else
                for (final h in sortedHsns)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(
                          'HSN: ${h.hsnCode}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          'Qty: ${h.qty.toStringAsFixed(1)} • Taxable: $symbol${h.taxableValue.toStringAsFixed(2)}',
                        ),
                        trailing: Text(
                          '$symbol${h.totalTax.toStringAsFixed(2)}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ),

              if (zatcaQr != null) ...[
                const SizedBox(height: 14),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text(
                          'Saudi ZATCA Phase 1 TLV QR',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        QrImageView(
                          data: zatcaQr,
                          size: 150,
                          backgroundColor: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
