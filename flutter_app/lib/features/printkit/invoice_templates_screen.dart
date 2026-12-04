import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Invoice Templates Studio:
/// 7 Paper/Layout styles (5 A4 + 80mm/58mm Thermal) x 30 Visual Look Themes + live preview + PDF test.
class InvoiceTemplatesScreen extends ConsumerStatefulWidget {
  const InvoiceTemplatesScreen({super.key});

  @override
  ConsumerState<InvoiceTemplatesScreen> createState() =>
      _InvoiceTemplatesScreenState();
}

class _InvoiceTemplatesScreenState
    extends ConsumerState<InvoiceTemplatesScreen> {
  InvoiceTemplateConfig? _draft;
  String _lookCategory = 'All'; // All | Classic | Modern | Boutique
  late TextEditingController _footerCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _footerCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _footerCtrl.dispose();
    super.dispose();
  }

  void _initDraftIfNeeded(InvoiceTemplateConfig saved) {
    if (_draft == null) {
      _draft = saved;
      _footerCtrl.text = saved.footerNote;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz =
        ref.watch(businessProvider).valueOrNull ??
        const BusinessProfile(id: 'local', name: 'My Shop');
    final savedAsync = ref.watch(invoiceTemplateProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'इनवॉइस टेम्पलेट (30 डिज़ाइन)' : 'Invoice Templates',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: s.isHi ? 'टेस्ट PDF प्रिंट' : 'Test Print / PDF',
            onPressed: _draft == null
                ? null
                : () => InvoicePdfBuilder.printOrSave(
                    biz: biz,
                    inv: buildSamplePreviewInvoice(biz),
                    cfg: _draft!.copyWith(
                      footerNote: _footerCtrl.text.trim().isEmpty
                          ? 'Thank you! Visit again.'
                          : _footerCtrl.text.trim(),
                    ),
                  ),
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      body: savedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (saved) {
          _initDraftIfNeeded(saved);
          final cfg = _draft!;
          final look = cfg.look;
          final sample = buildSamplePreviewInvoice(biz);

          final filteredLooks = _lookCategory == 'All'
              ? invoiceLookThemes
              : invoiceLookThemes
                    .where((l) => l.category == _lookCategory)
                    .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
            children: [
              // Live Interactive Miniature Preview
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? KhataColors.darkCard
                      : const Color(0xFFEAEFF6),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: _LiveInvoicePreviewCard(
                    biz: biz,
                    inv: sample,
                    cfg: cfg.copyWith(
                      footerNote: _footerCtrl.text.trim().isEmpty
                          ? 'Thank you! Visit again.'
                          : _footerCtrl.text.trim(),
                    ),
                    look: look,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 1. Paper & Layout Style (7 Formats)
              Text(
                s.isHi
                    ? 'पेपर व लेआउट चुनें (7 फॉर्मेट)'
                    : 'Paper & Layout Format',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 76,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: InvoiceLayoutStyle.values.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final st = InvoiceLayoutStyle.values[idx];
                    final selected = cfg.layout == st;
                    return InkWell(
                      onTap: () =>
                          setState(() => _draft = cfg.copyWith(layout: st)),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        width: 146,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: selected
                              ? look.primary.withOpacity(0.12)
                              : Theme.of(context).cardTheme.color,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? look.primary
                                : Theme.of(context).dividerColor
                                      .withOpacity(0.3),
                            width: selected ? 1.8 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  st.isThermal
                                      ? Icons.receipt_long
                                      : Icons.description_outlined,
                                  size: 16,
                                  color: selected ? look.primary : null,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    st.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: selected ? look.primary : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              st.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10.5,
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // 2. 30 Look Themes Gallery
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isHi
                          ? 'इनवॉइस लुक / थीम (${invoiceLookThemes.length})'
                          : 'Invoice Looks (${invoiceLookThemes.length})',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    look.name,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: look.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final c in ['All', 'Classic', 'Modern', 'Boutique'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: _lookCategory == c,
                          onSelected: (_) => setState(() => _lookCategory = c),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.55,
                ),
                itemCount: filteredLooks.length,
                itemBuilder: (_, idx) {
                  final t = filteredLooks[idx];
                  final selected = cfg.lookId == t.id;
                  return InkWell(
                    onTap: () =>
                        setState(() => _draft = cfg.copyWith(lookId: t.id)),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? t.tint
                            : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? t.primary
                              : Theme.of(context).dividerColor
                                    .withOpacity(0.28),
                          width: selected ? 2.0 : 1.0,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: t.primary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                width: 12,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: t.accent,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              if (selected) ...[
                                const Spacer(),
                                Icon(
                                  Icons.check_circle,
                                  size: 15,
                                  color: t.primary,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: selected
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: selected ? t.primary : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),

              // 3. Invoice Fields & Footer Note
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      title: Text(
                        s.isHi
                            ? 'GSTIN / टैक्स नंबर दिखाएँ'
                            : 'Show GSTIN / Tax ID',
                      ),
                      value: cfg.showGstin,
                      onChanged: (v) =>
                          setState(() => _draft = cfg.copyWith(showGstin: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text(
                        s.isHi
                            ? 'HSN / SAC कोड कॉलम दिखाएँ'
                            : 'Show HSN Code Column',
                      ),
                      value: cfg.showHsn,
                      onChanged: (v) =>
                          setState(() => _draft = cfg.copyWith(showHsn: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text(
                        s.isHi
                            ? 'CGST / SGST टैक्स ब्रेकअप'
                            : 'Show Tax Breakup',
                      ),
                      value: cfg.showTaxBreakup,
                      onChanged: (v) => setState(
                        () => _draft = cfg.copyWith(showTaxBreakup: v),
                      ),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text(
                        s.isHi
                            ? 'बिल पर UPI QR कोड दिखाएँ'
                            : 'Show UPI Payment QR',
                      ),
                      value: cfg.showUpiQr,
                      onChanged: (v) =>
                          setState(() => _draft = cfg.copyWith(showUpiQr: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      title: Text(
                        s.isHi
                            ? 'हस्ताक्षर बॉक्स (Signatory)'
                            : 'Show Signature Block',
                      ),
                      value: cfg.showSignature,
                      onChanged: (v) => setState(
                        () => _draft = cfg.copyWith(showSignature: v),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _footerCtrl,
                onChanged: (_) => setState(() {}),
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'फ़ुटर संदेश (Footer Note)'
                      : 'Invoice Footer Note',
                  hintText: 'Thank you! Visit again.',
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _draft == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 8, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () => InvoicePdfBuilder.printOrSave(
                          biz: biz,
                          inv: buildSamplePreviewInvoice(biz),
                          cfg: _draft!.copyWith(
                            footerNote: _footerCtrl.text.trim().isEmpty
                                ? 'Thank you! Visit again.'
                                : _footerCtrl.text.trim(),
                          ),
                        ),
                        icon: const Icon(Icons.print),
                        label: Text(s.isHi ? 'प्रिंट प्रीव्यू' : 'Test PDF'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.brandIndigo,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _saving
                            ? null
                            : () async {
                                setState(() => _saving = true);
                                try {
                                  final finalCfg = _draft!.copyWith(
                                    footerNote: _footerCtrl.text.trim().isEmpty
                                        ? 'Thank you! Visit again.'
                                        : _footerCtrl.text.trim(),
                                  );
                                  await ref
                                      .read(invoiceTemplateProvider.notifier)
                                      .saveConfig(finalCfg);
                                  if (!mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        s.isHi
                                            ? 'इनवॉइस टेम्पलेट सेव हो गया!'
                                            : 'Default invoice template saved!',
                                      ),
                                    ),
                                  );
                                } finally {
                                  if (mounted) setState(() => _saving = false);
                                }
                              },
                        icon: const Icon(Icons.check),
                        label: Text(
                          s.isHi
                              ? 'डिफ़ॉल्ट सेट करें'
                              : 'Save Default Template',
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
}

class _LiveInvoicePreviewCard extends StatelessWidget {
  final BusinessProfile biz;
  final InvoiceRecord inv;
  final InvoiceTemplateConfig cfg;
  final InvoiceLookTheme look;

  const _LiveInvoicePreviewCard({
    required this.biz,
    required this.inv,
    required this.cfg,
    required this.look,
  });

  @override
  Widget build(BuildContext context) {
    final sym = biz.currencySymbol;
    final isThermal = cfg.layout.isThermal;
    final width = cfg.layout == InvoiceLayoutStyle.thermal58mm
        ? 215.0
        : (isThermal ? 260.0 : double.infinity);

    final isBanner =
        cfg.layout == InvoiceLayoutStyle.a4Banner ||
        look.motif == InvoiceLookMotif.solidBanner;
    final isClassic = cfg.layout == InvoiceLayoutStyle.a4Classic;
    final upiData = KhataOfflineDb.instance.native.buildUpiQr(
      biz.upiId.isNotEmpty ? biz.upiId : 'shop@upi',
      biz.name,
      inv.grandTotal,
      inv.billNo,
    );

    return Container(
      width: width,
      padding: EdgeInsets.all(isThermal ? 12 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isThermal ? 4 : 10),
        border: Border.all(
          color: isClassic ? Colors.black87 : look.accent.withOpacity(0.55),
          width: isClassic ? 1.3 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: TextStyle(
          color: Colors.black87,
          fontSize: isThermal ? 10 : 11,
          fontFamily: isThermal ? 'monospace' : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            if (isThermal) ...[
              Text(
                biz.name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
              if (cfg.showGstin)
                Text(
                  'GSTIN: ${biz.gstin.isEmpty ? '27AAAAA0000A1Z5' : biz.gstin}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9, color: Colors.black54),
                ),
              const Divider(height: 10),
              Text(
                'Bill: ${inv.billNo}  •  ${inv.partyName}',
                style: const TextStyle(fontSize: 9.5),
              ),
              const Divider(height: 10),
            ] else ...[
              Container(
                padding: isBanner
                    ? const EdgeInsets.all(10)
                    : const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: isBanner ? look.primary : null,
                  borderRadius: isBanner ? BorderRadius.circular(6) : null,
                  border: !isBanner
                      ? Border(
                          bottom: BorderSide(color: look.accent, width: 1.8),
                        )
                      : null,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          biz.name,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: isBanner ? Colors.white : look.primary,
                          ),
                        ),
                        if (cfg.showGstin)
                          Text(
                            'GSTIN: ${biz.gstin.isEmpty ? '27AAAAA0000A1Z5' : biz.gstin}',
                            style: TextStyle(
                              fontSize: 9,
                              color: isBanner ? Colors.white70 : Colors.black54,
                            ),
                          ),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: isBanner
                            ? Colors.white.withOpacity(0.18)
                            : look.tint,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'TAX INVOICE',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: isBanner ? Colors.white : look.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
            ],

            // Table Header
            Container(
              color: isThermal
                  ? Colors.transparent
                  : (isClassic ? Colors.grey.shade200 : look.primary),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    flex: 4,
                    child: Text(
                      'Item',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                        color: (isThermal || isClassic)
                            ? Colors.black
                            : Colors.white,
                      ),
                    ),
                  ),
                  if (!isThermal && cfg.showHsn)
                    Expanded(
                      flex: 2,
                      child: Text(
                        'HSN',
                        textAlign: TextAlign.right,
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 9.5,
                          color: isClassic ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      'Qty',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                        color: (isThermal || isClassic)
                            ? Colors.black
                            : Colors.white,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Text(
                      'Total',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 9.5,
                        color: (isThermal || isClassic)
                            ? Colors.black
                            : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Sample Rows
            for (final it in inv.items)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade200),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        it.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 9.5),
                      ),
                    ),
                    if (!isThermal && cfg.showHsn)
                      Expanded(
                        flex: 2,
                        child: Text(
                          it.hsnCode,
                          textAlign: TextAlign.right,
                          style: const TextStyle(fontSize: 9),
                        ),
                      ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        '${it.qty.toStringAsFixed(0)} ${it.unit}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontSize: 9),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        '$sym${it.lineTotal.toStringAsFixed(0)}',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 8),

            // Bottom: QR + Grand Total
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (cfg.showUpiQr) ...[
                  QrImageView(
                    data: upiData,
                    size: isThermal ? 36 : 44,
                    padding: EdgeInsets.zero,
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (cfg.showTaxBreakup)
                        Text(
                          'GST: $sym${inv.taxTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 9,
                            color: Colors.black54,
                          ),
                        ),
                      Container(
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: isClassic ? Colors.grey.shade200 : look.tint,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          'Total: $sym${inv.grandTotal.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w900,
                            color: isClassic ? Colors.black : look.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              cfg.footerNote,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 9, color: Colors.black54),
            ),
          ],
        ),
      ),
    );
  }
}
