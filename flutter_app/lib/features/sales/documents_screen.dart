import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Estimates, Delivery Challans & Returns Hub with 1-tap conversion to Invoice.
class DocumentsScreen extends ConsumerStatefulWidget {
  const DocumentsScreen({super.key});

  @override
  ConsumerState<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends ConsumerState<DocumentsScreen> {
  String _docFilter = 'estimate'; // estimate | challan | return

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoicesAsync = ref.watch(invoicesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'अनुमान, चालान व रिटर्न' : 'Estimates, Challans & Returns',
        ),
      ),
      body: invoicesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (all) {
          final docs = all.where((i) {
            if (_docFilter == 'estimate') {
              return i.docType == 'estimate' ||
                  i.docType == 'proforma' ||
                  i.docType == 'sale_order';
            }
            return i.docType == _docFilter;
          }).toList();
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: SegmentedButton<String>(
                  segments: [
                    ButtonSegment(
                      value: 'estimate',
                      label: Text(s.isHi ? 'अनुमान' : 'Estimates'),
                    ),
                    ButtonSegment(
                      value: 'challan',
                      label: Text(s.isHi ? 'चालान' : 'Challans'),
                    ),
                    ButtonSegment(
                      value: 'return',
                      label: Text(s.isHi ? 'रिटर्न' : 'Returns'),
                    ),
                  ],
                  selected: {_docFilter},
                  onSelectionChanged: (v) =>
                      setState(() => _docFilter = v.first),
                ),
              ),
              Expanded(
                child: docs.isEmpty
                    ? Center(
                        child: Text(
                          s.isHi
                              ? 'POS कार्ट में Estimate या Challan चुनकर नया डॉक्यूमेंट बनाएँ।'
                              : 'Select Estimate or Challan in POS Cart to create one.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: KhataColors.mutedSlate),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                        itemCount: docs.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 8),
                        itemBuilder: (_, idx) =>
                            _DocTile(doc: docs[idx], symbol: symbol),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _DocTile extends ConsumerWidget {
  final InvoiceRecord doc;
  final String symbol;
  const _DocTile({required this.doc, required this.symbol});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final dt = DateFormat('dd MMM yyyy, hh:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(doc.createdAt));

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => context.push('/invoice-detail', extra: doc),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${doc.billNo} • ${doc.partyName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${doc.items.length} items • $dt',
                      style: const TextStyle(
                        fontSize: 12,
                        color: KhataColors.mutedSlate,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$symbol${doc.grandTotal.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Print / Save PDF',
                onPressed: () async {
                  final b = await ref.read(businessProvider.future);
                  final cfg = await ref.read(invoiceTemplateProvider.future);
                  await InvoicePdfBuilder.printOrSave(
                    biz: b,
                    inv: doc,
                    cfg: cfg,
                  );
                },
                icon: const Icon(Icons.print_outlined),
              ),
              if (doc.docType == 'estimate' || doc.docType == 'challan')
                FilledButton.tonalIcon(
                  onPressed: () async {
                    await ref
                        .read(khataDbProvider)
                        .convertDocToInvoice(doc.id, markPaid: true);
                    ref.invalidate(invoicesProvider);
                    ref.invalidate(productsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('${doc.billNo} converted to Invoice!'),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.receipt_long, size: 16),
                  label: Text(s.isHi ? 'बिल बनाएँ' : 'Convert to Bill'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
