import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'khazana_invoice_paper.dart';

export 'khazana_invoice_paper.dart';

/// Khazana-style Invoice Preview & Templates Studio (`< Preview`):
/// Clean A4/A5/Thermal live paper preview, Paper size pill, Look gallery,
/// Colour picker, Customise fields sheet, and Print / Share PDF dock.
class InvoiceTemplatesScreen extends ConsumerStatefulWidget {
  final InvoiceRecord? previewInvoice;
  final InvoiceExtraMeta? initialExtraMeta;

  const InvoiceTemplatesScreen({
    super.key,
    this.previewInvoice,
    this.initialExtraMeta,
  });

  @override
  ConsumerState<InvoiceTemplatesScreen> createState() =>
      _InvoiceTemplatesScreenState();
}

class _InvoiceTemplatesScreenState
    extends ConsumerState<InvoiceTemplatesScreen> {
  InvoiceTemplateConfig? _draft;
  late TextEditingController _footerCtrl;
  bool _saving = false;
  bool _sharing = false;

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

  InvoiceTemplateConfig _effectiveDraft() {
    return _draft!.copyWith(
      footerNote: _footerCtrl.text.trim().isEmpty
          ? 'Thank you! Visit again.'
          : _footerCtrl.text.trim(),
    );
  }

  Future<void> _sharePdf(
    BusinessProfile biz,
    InvoiceRecord inv,
    InvoiceExtraMeta meta,
  ) async {
    setState(() => _sharing = true);
    try {
      final bytes = await InvoicePdfBuilder.buildPdf(
        biz: biz,
        inv: inv,
        cfg: _effectiveDraft(),
        extraMeta: meta,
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
    final biz =
        ref.watch(businessProvider).valueOrNull ??
        const BusinessProfile(id: 'local', name: 'My Shop');
    final savedAsync = ref.watch(invoiceTemplateProvider);
    final savedVal = savedAsync.valueOrNull;
    if (savedVal != null) {
      _initDraftIfNeeded(savedVal);
    }
    final inv = widget.previewInvoice ?? buildSamplePreviewInvoice(biz);
    final loadedMeta = widget.previewInvoice != null
        ? (ref.watch(invoiceMetaProvider(inv.id)).valueOrNull ??
              const InvoiceExtraMeta())
        : const InvoiceExtraMeta();
    final extraMeta = widget.initialExtraMeta ?? loadedMeta;

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? KhataColors.darkBg : KhataColors.lightBg;

    return Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Text(
          s.isHi ? 'प्रीव्यू' : 'Preview',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_draft != null) ...[
            IconButton(
              tooltip: s.isHi ? 'फ़ील्ड व फ़ुटर सेटिंग्स' : 'Customise fields',
              icon: const Icon(Icons.tune_rounded, size: 21),
              onPressed: () => _showCustomiseSheet(s.isHi),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: FilledButton.tonalIcon(
                onPressed: _saving
                    ? null
                    : () async {
                        setState(() => _saving = true);
                        try {
                          await ref
                              .read(invoiceTemplateProvider.notifier)
                              .saveConfig(_effectiveDraft());
                          if (!mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                s.isHi
                                    ? 'डिफ़ॉल्ट टेम्पलेट सेव हो गया!'
                                    : 'Default invoice template saved!',
                              ),
                            ),
                          );
                        } finally {
                          if (mounted) setState(() => _saving = false);
                        }
                      },
                icon: const Icon(Icons.check, size: 17),
                label: Text(_saving ? '...' : (s.isHi ? 'सेव' : 'Save')),
              ),
            ),
          ],
        ],
      ),
      body: savedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (saved) {
          _initDraftIfNeeded(saved);
          final cfg = _effectiveDraft();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            children: [
              // Top Metadata Chips (Bill No + Paper Dimensions)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: isDark ? KhataColors.darkCard : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isDark
                            ? KhataColors.darkBorder
                            : KhataColors.lightBorder,
                      ),
                    ),
                    child: Text(
                      inv.billNo,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: KhataColors.softIndigo(isDark),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      cfg.paperDimensionsLabel,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? KhataColors.navIndigoLight
                            : KhataColors.brandIndigo,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Live Full-Page Invoice Preview Sheet
              Center(
                child: LayoutBuilder(
                  builder: (_, constraints) {
                    final maxW = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : 360.0;
                    final previewW = cfg.paperSize == '58mm'
                        ? 215.0
                        : (cfg.paperSize == '80mm'
                              ? 260.0
                              : (cfg.paperSize == 'a5'
                                    ? (maxW * 0.84).clamp(240.0, 320.0)
                                    : maxW));
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: previewW,
                      child: LiveInvoicePaperPreview(
                        biz: biz,
                        inv: inv,
                        cfg: cfg,
                        extraMeta: extraMeta,
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Paper size segmented pill (A4 | A5 | 80mm | 58mm)
              Text(
                s.isHi ? 'पेपर साइज़ (Paper size)' : 'Paper size',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KhataColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: isDark ? KhataColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    for (final opt in const [
                      (id: 'a4', label: 'A4'),
                      (id: 'a5', label: 'A5'),
                      (id: '80mm', label: '80mm'),
                      (id: '58mm', label: '58mm'),
                    ])
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(24),
                          onTap: () {
                            setState(() {
                              if (opt.id == '80mm') {
                                _draft = _draft!.copyWith(
                                  paperSize: '80mm',
                                  layout: InvoiceLayoutStyle.thermal80mm,
                                );
                              } else if (opt.id == '58mm') {
                                _draft = _draft!.copyWith(
                                  paperSize: '58mm',
                                  layout: InvoiceLayoutStyle.thermal58mm,
                                );
                              } else {
                                final nextLayout = _draft!.layout.isThermal
                                    ? InvoiceLayoutStyle.a4Modern
                                    : _draft!.layout;
                                _draft = _draft!.copyWith(
                                  paperSize: opt.id,
                                  layout: nextLayout,
                                );
                              }
                            });
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: cfg.paperSize == opt.id
                                  ? KhataColors.brandIndigo
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Text(
                              opt.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: cfg.paperSize == opt.id
                                    ? Colors.white
                                    : (isDark
                                          ? KhataColors.navInactive
                                          : KhataColors.mutedSlate),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Look Horizontal Gallery
              Text(
                s.isHi ? 'टेम्पलेट लुक (Look)' : 'Look',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KhataColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 124,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: invoiceLookThemes.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final t = invoiceLookThemes[idx];
                    final selected = cfg.lookId == t.id;
                    final thumbColor = t.isMonochrome
                        ? null
                        : (cfg.customColorValue != null
                              ? Color(cfg.customColorValue!)
                              : null);
                    return InkWell(
                      onTap: () => setState(() {
                        final nextLayout = cfg.isThermalPaper
                            ? cfg.layout
                            : layoutForLookMotif(t.motif);
                        _draft = _draft!.copyWith(
                          lookId: t.id,
                          layout: nextLayout,
                        );
                      }),
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        children: [
                          MiniTemplateThumbnail(
                            look: t,
                            selected: selected,
                            overrideColor: thumbColor,
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 74,
                            child: Text(
                              t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: selected
                                    ? KhataColors.brandIndigo
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              // Colour Picker Bar
              Text(
                s.isHi ? 'रंग (Colour)' : 'Colour',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: KhataColors.mutedSlate,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => showTemplateColorPickerSheet(
                  context: context,
                  cfg: cfg,
                  onPickColor: (val) => setState(
                    () => _draft = val == null
                        ? cfg.copyWith(clearCustomColor: true)
                        : cfg.copyWith(customColorValue: val),
                  ),
                ),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? KhataColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark
                          ? KhataColors.darkBorder
                          : KhataColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: cfg.effectivePrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          cfg.effectiveColorHex,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _draft == null
          ? null
          : Container(
              decoration: BoxDecoration(
                color: isDark ? KhataColors.darkSurface : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: KhataColors.brandIndigo,
                            side: BorderSide(
                              color: isDark
                                  ? KhataColors.darkBorder
                                  : KhataColors.lightBorder,
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () => InvoicePdfBuilder.printOrSave(
                            biz: biz,
                            inv: inv,
                            cfg: _effectiveDraft(),
                            extraMeta: extraMeta,
                          ),
                          icon: const Icon(Icons.print_outlined, size: 19),
                          label: Text(
                            s.isHi ? 'प्रिंट' : 'Print',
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
                          onPressed: _sharing
                              ? null
                              : () => _sharePdf(biz, inv, extraMeta),
                          icon: const Icon(Icons.share_outlined, size: 19),
                          label: Text(
                            _sharing
                                ? '...'
                                : (s.isHi ? 'PDF शेयर करें' : 'Share PDF'),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  void _showCustomiseSheet(bool isHi) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cur = _effectiveDraft();
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                4,
                16,
                18 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isHi
                          ? 'इनवॉइस फ़ील्ड्स व फ़ुटर'
                          : 'Invoice fields & footer',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (!cur.isThermalPaper) ...[
                      Text(
                        isHi ? 'लेआउट स्टाइल' : 'Layout style',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: KhataColors.mutedSlate,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final st in InvoiceLayoutStyle.values.where(
                            (e) => !e.isThermal,
                          ))
                            ChoiceChip(
                              label: Text(
                                st.label.replaceAll(' (A4)', ''),
                                style: const TextStyle(fontSize: 12),
                              ),
                              selected: cur.layout == st,
                              onSelected: (_) {
                                setState(
                                  () => _draft = _draft!.copyWith(layout: st),
                                );
                                setSheet(() {});
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHi
                            ? 'GSTIN / टैक्स नंबर दिखाएँ'
                            : 'Show GSTIN / Tax ID',
                      ),
                      value: cur.showGstin,
                      onChanged: (v) {
                        setState(() => _draft = _draft!.copyWith(showGstin: v));
                        setSheet(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHi
                            ? 'HSN / SAC कोड कॉलम दिखाएँ'
                            : 'Show HSN Code Column',
                      ),
                      value: cur.showHsn,
                      onChanged: (v) {
                        setState(() => _draft = _draft!.copyWith(showHsn: v));
                        setSheet(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHi ? 'CGST / SGST टैक्स ब्रेकअप' : 'Show Tax Breakup',
                      ),
                      value: cur.showTaxBreakup,
                      onChanged: (v) {
                        setState(
                          () => _draft = _draft!.copyWith(showTaxBreakup: v),
                        );
                        setSheet(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHi
                            ? 'बिल पर UPI QR कोड दिखाएँ'
                            : 'Show UPI Payment QR',
                      ),
                      value: cur.showUpiQr,
                      onChanged: (v) {
                        setState(() => _draft = _draft!.copyWith(showUpiQr: v));
                        setSheet(() {});
                      },
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        isHi
                            ? 'हस्ताक्षर बॉक्स (Signatory)'
                            : 'Show Signature Block',
                      ),
                      value: cur.showSignature,
                      onChanged: (v) {
                        setState(
                          () => _draft = _draft!.copyWith(showSignature: v),
                        );
                        setSheet(() {});
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _footerCtrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: isHi
                            ? 'फ़ुटर संदेश (Footer Note)'
                            : 'Invoice Footer Note',
                        hintText: 'Thank you! Visit again.',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
