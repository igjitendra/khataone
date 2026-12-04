import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Invoice Preview & Templates Studio:
/// Paper sizes (A4, A5, 80mm, 58mm), 5 A4/A5 Layouts, 30 Visual Look Templates
/// with miniature wireframe thumbnails, custom Colour picker, Watermark preview,
/// and Print / Share PDF / Save Default actions.
class InvoiceTemplatesScreen extends ConsumerStatefulWidget {
  final InvoiceRecord? previewInvoice;
  const InvoiceTemplatesScreen({super.key, this.previewInvoice});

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
  bool _sharing = false;

  static const _presetColors = [
    Color(0xFF4953CF),
    Color(0xFF1D254C),
    Color(0xFF0F766E),
    Color(0xFF235347),
    Color(0xFF111827),
    Color(0xFFB91C1C),
    Color(0xFFD97706),
    Color(0xFF6D28D9),
    Color(0xFF881337),
    Color(0xFF5C4033),
  ];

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

  Future<void> _sharePdf(BusinessProfile biz, InvoiceRecord inv) async {
    setState(() => _sharing = true);
    try {
      final bytes = await InvoicePdfBuilder.buildPdf(
        biz: biz,
        inv: inv,
        cfg: _effectiveDraft(),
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

  void _pickColor(InvoiceTemplateConfig cfg) {
    final hexCtrl = TextEditingController(text: cfg.effectiveColorHex);
    String? hexError;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              4,
              18,
              20 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Invoice Accent Colour',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        setState(
                          () => _draft = cfg.copyWith(clearCustomColor: true),
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text('Reset to Theme'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final col in _presetColors)
                      InkWell(
                        onTap: () {
                          setState(
                            () => _draft = cfg.copyWith(
                              customColorValue: col.toARGB32(),
                            ),
                          );
                          Navigator.pop(ctx);
                        },
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: col,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color:
                                  cfg.effectivePrimary.toARGB32() ==
                                      col.toARGB32()
                                  ? Colors.black
                                  : Colors.white,
                              width: 2.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: col.withOpacity(0.32),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                          child:
                              cfg.effectivePrimary.toARGB32() == col.toARGB32()
                              ? const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 20,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: hexCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: InputDecoration(
                          labelText: 'Custom Hex Colour',
                          hintText: '#4953CF',
                          errorText: hexError,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    FilledButton(
                      onPressed: () {
                        final parsed = InvoiceTemplateConfig.parseHexColor(
                          hexCtrl.text,
                        );
                        if (parsed == null) {
                          setSheet(() => hexError = 'Enter 6-digit hex');
                          return;
                        }
                        setState(
                          () => _draft = cfg.copyWith(
                            customColorValue: parsed.toARGB32(),
                          ),
                        );
                        Navigator.pop(ctx);
                      },
                      child: const Text('Apply'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz =
        ref.watch(businessProvider).valueOrNull ??
        const BusinessProfile(id: 'local', name: 'My Shop');
    final savedAsync = ref.watch(invoiceTemplateProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'इनवॉइस प्रीव्यू व टेम्पलेट' : 'Preview',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (_draft != null)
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
                label: Text(
                  _saving ? '...' : (s.isHi ? 'सेव' : 'Save Default'),
                ),
              ),
            ),
        ],
      ),
      body: savedAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (saved) {
          _initDraftIfNeeded(saved);
          final cfg = _effectiveDraft();
          final inv = widget.previewInvoice ?? buildSamplePreviewInvoice(biz);

          final filteredLooks = _lookCategory == 'All'
              ? invoiceLookThemes
              : invoiceLookThemes
                    .where((l) => l.category == _lookCategory)
                    .toList();

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 6, 14, 100),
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
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: cfg.paperSize == '58mm'
                      ? 235
                      : (cfg.paperSize == '80mm'
                            ? 285
                            : (cfg.paperSize == 'a5' ? 320 : double.infinity)),
                  child: LiveInvoicePaperPreview(biz: biz, inv: inv, cfg: cfg),
                ),
              ),
              const SizedBox(height: 16),

              // Paper size segmented pill (A4 | A5 | 80mm | 58mm)
              Text(
                s.isHi ? 'पेपर साइज़ (Paper size)' : 'Paper size',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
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
              const SizedBox(height: 14),

              // Structure / Layout Selector (when A4 / A5)
              if (!cfg.isThermalPaper) ...[
                Text(
                  s.isHi ? 'लेआउट स्टाइल' : 'Layout style',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final st in InvoiceLayoutStyle.values.where(
                        (e) => !e.isThermal,
                      ))
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(
                              st.label.replaceAll(' (A4)', ''),
                              style: const TextStyle(fontSize: 12),
                            ),
                            selected: cfg.layout == st,
                            onSelected: (_) => setState(
                              () => _draft = _draft!.copyWith(layout: st),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Look Horizontal Gallery with Wireframe Miniature Thumbnails
              Row(
                children: [
                  Expanded(
                    child: Text(
                      s.isHi
                          ? 'टेम्पलेट लुक (${filteredLooks.length})'
                          : 'Look (${filteredLooks.length})',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  for (final c in const [
                    'All',
                    'Classic',
                    'Modern',
                    'Boutique',
                  ])
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => setState(() => _lookCategory = c),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: _lookCategory == c
                                ? KhataColors.brandIndigo
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            c,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: _lookCategory == c
                                  ? Colors.white
                                  : KhataColors.mutedSlate,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 128,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: filteredLooks.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, idx) {
                    final t = filteredLooks[idx];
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
                            : switch (t.motif) {
                                InvoiceLookMotif.traditionalBoxed ||
                                InvoiceLookMotif.monochrome =>
                                  InvoiceLayoutStyle.a4Classic,
                                InvoiceLookMotif.grid ||
                                InvoiceLookMotif.compactTwoCol =>
                                  InvoiceLayoutStyle.a4Framed,
                                InvoiceLookMotif.solidBanner =>
                                  InvoiceLayoutStyle.a4Banner,
                                _ => InvoiceLayoutStyle.a4Modern,
                              };
                        _draft = _draft!.copyWith(
                          lookId: t.id,
                          layout: nextLayout,
                        );
                      }),
                      borderRadius: BorderRadius.circular(12),
                      child: Column(
                        children: [
                          _MiniTemplateThumbnail(
                            look: t,
                            selected: selected,
                            overrideColor: thumbColor,
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 76,
                            child: Text(
                              t.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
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
              const SizedBox(height: 14),

              // Colour Picker Bar
              Text(
                s.isHi ? 'रंग (Colour)' : 'Colour',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _pickColor(cfg),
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
                        width: 24,
                        height: 24,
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
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down_rounded),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Invoice Fields & Footer Note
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
                      onChanged: (v) => setState(
                        () => _draft = _draft!.copyWith(showGstin: v),
                      ),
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
                          setState(() => _draft = _draft!.copyWith(showHsn: v)),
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
                        () => _draft = _draft!.copyWith(showTaxBreakup: v),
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
                      onChanged: (v) => setState(
                        () => _draft = _draft!.copyWith(showUpiQr: v),
                      ),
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
                        () => _draft = _draft!.copyWith(showSignature: v),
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
                          inv:
                              widget.previewInvoice ??
                              buildSamplePreviewInvoice(biz),
                          cfg: _effectiveDraft(),
                        ),
                        icon: const Icon(Icons.print_outlined),
                        label: Text(
                          s.isHi ? 'प्रिंट' : 'Print',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.brandIndigo,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: _sharing
                            ? null
                            : () => _sharePdf(
                                biz,
                                widget.previewInvoice ??
                                    buildSamplePreviewInvoice(biz),
                              ),
                        icon: const Icon(Icons.share_outlined),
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
    );
  }
}

class _MiniTemplateThumbnail extends StatelessWidget {
  final InvoiceLookTheme look;
  final bool selected;
  final Color? overrideColor;

  const _MiniTemplateThumbnail({
    required this.look,
    required this.selected,
    this.overrideColor,
  });

  @override
  Widget build(BuildContext context) {
    final primary = look.isMonochrome
        ? const Color(0xFF111827)
        : (overrideColor ?? look.primary);
    final accent = look.isMonochrome
        ? const Color(0xFF374151)
        : (overrideColor != null
              ? Color.lerp(overrideColor!, Colors.white, 0.22)!
              : look.accent);
    final tint = look.isMonochrome
        ? const Color(0xFFF3F4F6)
        : (overrideColor != null
              ? Color.lerp(overrideColor!, Colors.white, 0.90)!
              : look.tint);
    final isBanner =
        look.motif == InvoiceLookMotif.solidBanner ||
        look.motif == InvoiceLookMotif.accentBar;
    final isBoxed =
        look.motif == InvoiceLookMotif.traditionalBoxed ||
        look.motif == InvoiceLookMotif.monochrome;
    final isGrid =
        isBoxed ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.checker;
    final isDouble = look.motif == InvoiceLookMotif.doubleFrame;
    final isMinimal = look.motif == InvoiceLookMotif.clean;
    final borderHighlight = selected ? primary : const Color(0xFFD5D9E6);

    return Container(
      width: 74,
      height: 94,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderHighlight, width: selected ? 2.2 : 1.0),
        boxShadow: selected
            ? [BoxShadow(color: primary.withOpacity(0.18), blurRadius: 8)]
            : null,
      ),
      child: Container(
        decoration: isBoxed
            ? BoxDecoration(
                border: Border.all(color: Colors.black87, width: 0.7),
              )
            : null,
        padding: isBoxed ? const EdgeInsets.all(2.5) : EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: isBanner ? 15 : 9,
              decoration: BoxDecoration(
                color: isBanner
                    ? primary
                    : (isMinimal || isBoxed ? Colors.transparent : tint),
                borderRadius: BorderRadius.circular(isBoxed ? 0 : 2.5),
                border: Border(
                  top: isDouble
                      ? BorderSide(color: primary, width: 2)
                      : BorderSide.none,
                  bottom: !isBanner
                      ? BorderSide(
                          color: isMinimal ? Colors.black26 : accent,
                          width: 1.2,
                        )
                      : BorderSide.none,
                ),
              ),
              child: isBanner
                  ? Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(left: 3),
                          width: 18,
                          height: 3,
                          color: Colors.white,
                        ),
                        Container(
                          margin: const EdgeInsets.only(right: 3),
                          width: 10,
                          height: 3,
                          color: Colors.white70,
                        ),
                      ],
                    )
                  : null,
            ),
            const SizedBox(height: 5),
            Row(
              children: [
                Container(width: 24, height: 3, color: const Color(0xFFD1D5DB)),
                const Spacer(),
                if (look.motif == InvoiceLookMotif.compactTwoCol)
                  Container(
                    width: 16,
                    height: 3,
                    color: const Color(0xFFD1D5DB),
                  ),
              ],
            ),
            const SizedBox(height: 5),
            Container(
              height: 5.5,
              color: isBoxed || isMinimal
                  ? const Color(0xFFE5E7EB)
                  : primary.withOpacity(0.88),
            ),
            Expanded(
              child: Container(
                decoration: isGrid
                    ? BoxDecoration(
                        border: Border.all(color: Colors.black26, width: 0.5),
                      )
                    : null,
                padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Container(height: 2.5, color: const Color(0xFFE5E7EB)),
                    Container(height: 2.5, color: const Color(0xFFE5E7EB)),
                    Container(height: 2.5, color: const Color(0xFFE5E7EB)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 3),
            Align(
              alignment: Alignment.centerRight,
              child: Container(
                width: 24,
                height: 5,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Complete, accurate live paper invoice preview matching the PDF output & Khazana Preview.
class LiveInvoicePaperPreview extends StatelessWidget {
  final BusinessProfile biz;
  final InvoiceRecord inv;
  final InvoiceTemplateConfig cfg;

  const LiveInvoicePaperPreview({
    super.key,
    required this.biz,
    required this.inv,
    required this.cfg,
  });

  @override
  Widget build(BuildContext context) {
    final sym = biz.currencySymbol;
    final look = cfg.look;
    final primary = cfg.effectivePrimary;
    final accent = cfg.effectiveAccent;
    final tint = cfg.effectiveTint;
    final isThermal = cfg.isThermalPaper;
    final isBanner =
        cfg.layout == InvoiceLayoutStyle.a4Banner ||
        look.motif == InvoiceLookMotif.solidBanner ||
        (look.motif == InvoiceLookMotif.accentBar &&
            cfg.layout == InvoiceLayoutStyle.a4Modern);
    final isClassic =
        cfg.layout == InvoiceLayoutStyle.a4Classic ||
        look.motif == InvoiceLookMotif.traditionalBoxed ||
        look.motif == InvoiceLookMotif.monochrome;
    final isFramed =
        cfg.layout == InvoiceLayoutStyle.a4Framed ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.compactTwoCol;
    final isGrid =
        isClassic ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.checker;
    final isDoubleFrame = look.motif == InvoiceLookMotif.doubleFrame;
    final isPillHeader =
        look.motif == InvoiceLookMotif.pillHeader ||
        look.motif == InvoiceLookMotif.shopBill;
    final hasLogo = biz.logoPath.isNotEmpty && File(biz.logoPath).existsSync();
    final dtStr = DateFormat('MMM d, yyyy')
        .format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt));

    final upiData = biz.upiId.isNotEmpty
        ? KhataOfflineDb.instance.native.buildUpiQr(
            biz.upiId,
            biz.name,
            inv.grandTotal,
            inv.billNo,
          )
        : '';

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isThermal ? 6 : 12),
        border: Border.all(
          color: isClassic ? Colors.black87 : const Color(0xFFE0E3EE),
          width: isClassic ? 1.3 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Subtle Background Watermark
          Positioned.fill(
            child: IgnorePointer(
              child: Center(
                child: Transform.rotate(
                  angle: -0.52,
                  child: Text(
                    'KHATAONE',
                    style: TextStyle(
                      fontSize: isThermal ? 28 : 44,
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
            padding: EdgeInsets.all(isThermal ? 14 : 16),
            child: DefaultTextStyle(
              style: TextStyle(
                color: Colors.black87,
                fontSize: isThermal ? 10.5 : 10.5,
                fontFamily: isThermal ? 'monospace' : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Header
                  if (isThermal) ...[
                    if (hasLogo) ...[
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.file(
                            File(biz.logoPath),
                            width: 38,
                            height: 38,
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
                    Text(
                      biz.name,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 13.5,
                      ),
                    ),
                    if (biz.address.isNotEmpty)
                      Text(
                        biz.address,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Colors.black54,
                        ),
                      ),
                    if (biz.phone.isNotEmpty)
                      Text(
                        'Ph: ${biz.phone}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 9.5,
                          color: Colors.black54,
                        ),
                      ),
                    if (cfg.showGstin && biz.gstin.isNotEmpty)
                      Text(
                        'GSTIN: ${biz.gstin}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 9,
                          color: Colors.black54,
                        ),
                      ),
                    const SizedBox(height: 6),
                    const Text(
                      'TAX INVOICE',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 11,
                      ),
                    ),
                    const Divider(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Bill No: ${inv.billNo}',
                          style: const TextStyle(fontSize: 9.5),
                        ),
                        Text(
                          'Date: $dtStr',
                          style: const TextStyle(fontSize: 9.5),
                        ),
                      ],
                    ),
                    Text(
                      'Customer: ${inv.partyName}',
                      style: const TextStyle(fontSize: 9.5),
                    ),
                    const Divider(height: 12),
                  ] else ...[
                    Container(
                      padding: EdgeInsets.all(
                        isBanner || isPillHeader ? 12 : 8,
                      ),
                      decoration: BoxDecoration(
                        color: isBanner
                            ? primary
                            : (isPillHeader ? tint : null),
                        borderRadius: (isBanner || isPillHeader)
                            ? BorderRadius.circular(8)
                            : null,
                        border: (isBanner || isPillHeader)
                            ? (isPillHeader ? Border.all(color: accent) : null)
                            : Border(
                                bottom: BorderSide(color: accent, width: 1.8),
                                top: isDoubleFrame
                                    ? BorderSide(color: primary, width: 3)
                                    : BorderSide.none,
                              ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (hasLogo) ...[
                            Container(
                              width: 34,
                              height: 34,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: Image.file(
                                File(biz.logoPath),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ],
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  biz.name,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w900,
                                    color: isBanner ? Colors.white : primary,
                                  ),
                                ),
                                if (biz.ownerName.isNotEmpty)
                                  Text(
                                    'Prop: ${biz.ownerName}',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      color: isBanner
                                          ? Colors.white70
                                          : Colors.black54,
                                    ),
                                  ),
                                if (biz.phone.isNotEmpty)
                                  Text(
                                    'Ph: ${biz.phone}',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      color: isBanner
                                          ? Colors.white70
                                          : Colors.black54,
                                    ),
                                  ),
                                if (biz.address.isNotEmpty)
                                  Text(
                                    biz.address,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 8,
                                      color: isBanner
                                          ? Colors.white70
                                          : Colors.black54,
                                    ),
                                  ),
                                if (cfg.showGstin && biz.gstin.isNotEmpty)
                                  Text(
                                    'GSTIN: ${biz.gstin}',
                                    style: TextStyle(
                                      fontSize: 8.5,
                                      fontWeight: FontWeight.w700,
                                      color: isBanner ? Colors.white : primary,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'TAX INVOICE',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w900,
                                  color: isBanner ? Colors.white : primary,
                                ),
                              ),
                              Text(
                                'Invoice no. ${inv.billNo}',
                                style: TextStyle(
                                  fontSize: 8.5,
                                  color: isBanner
                                      ? Colors.white70
                                      : Colors.black87,
                                ),
                              ),
                              Text(
                                'Date $dtStr',
                                style: TextStyle(
                                  fontSize: 8,
                                  color: isBanner
                                      ? Colors.white70
                                      : Colors.black54,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (isFramed)
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade400),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'BILL TO: ${inv.partyName}',
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${inv.status.toUpperCase()} • ${inv.paymentModes.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'BILL TO',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              color: primary,
                            ),
                          ),
                          Text(
                            inv.partyName,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 8),
                  ],

                  // Table Header
                  Container(
                    decoration: BoxDecoration(
                      color: isThermal
                          ? Colors.transparent
                          : (isClassic ? Colors.grey.shade200 : primary),
                      border: isGrid
                          ? Border.all(color: Colors.grey.shade700, width: 0.8)
                          : null,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 5,
                    ),
                    child: Row(
                      children: [
                        if (!isThermal)
                          SizedBox(
                            width: 16,
                            child: Text(
                              '#',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 9,
                                color: isClassic ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                        Expanded(
                          flex: 4,
                          child: Text(
                            'Item',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 9,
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
                                fontSize: 9,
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
                              fontSize: 9,
                              color: (isThermal || isClassic)
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                        if (!isThermal)
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Rate',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 9,
                                color: isClassic ? Colors.black : Colors.white,
                              ),
                            ),
                          ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Amount',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 9,
                              color: (isThermal || isClassic)
                                  ? Colors.black
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Line Items
                  for (int i = 0; i < inv.items.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: look.motif == InvoiceLookMotif.grid && i.isOdd
                            ? tint.withOpacity(0.5)
                            : null,
                        border: isGrid
                            ? Border(
                                left: BorderSide(color: Colors.grey.shade400),
                                right: BorderSide(color: Colors.grey.shade400),
                                bottom: BorderSide(color: Colors.grey.shade400),
                              )
                            : Border(
                                bottom: BorderSide(color: Colors.grey.shade200),
                              ),
                      ),
                      child: Row(
                        children: [
                          if (!isThermal)
                            SizedBox(
                              width: 16,
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(fontSize: 9),
                              ),
                            ),
                          Expanded(
                            flex: 4,
                            child: Text(
                              inv.items[i].name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 9),
                            ),
                          ),
                          if (!isThermal && cfg.showHsn)
                            Expanded(
                              flex: 2,
                              child: Text(
                                inv.items[i].hsnCode.isEmpty
                                    ? '-'
                                    : inv.items[i].hsnCode,
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 8.5),
                              ),
                            ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(fontSize: 8.5),
                            ),
                          ),
                          if (!isThermal)
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$sym${inv.items[i].unitPrice.toStringAsFixed(0)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 8.5),
                              ),
                            ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '$sym${inv.items[i].lineTotal.toStringAsFixed(2)}',
                              textAlign: TextAlign.right,
                              style: const TextStyle(
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 10),

                  // Amount in Words & Summary Block
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontStyle: FontStyle.italic,
                                color: Colors.black54,
                              ),
                            ),
                            if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              QrImageView(
                                data: upiData,
                                size: isThermal ? 42 : 48,
                                padding: EdgeInsets.zero,
                              ),
                            ],
                            if (!isThermal && biz.hasBankDetails) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Bank: ${biz.bankName} ${biz.bankAccountNo}',
                                style: const TextStyle(
                                  fontSize: 8,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _pRow(
                              'Subtotal',
                              '$sym${inv.subtotal.toStringAsFixed(2)}',
                            ),
                            if (cfg.showTaxBreakup && inv.taxTotal > 0)
                              _pRow(
                                'Tax',
                                '$sym${inv.taxTotal.toStringAsFixed(2)}',
                              ),
                            const Divider(height: 8),
                            _pRow(
                              'TOTAL',
                              '$sym${inv.grandTotal.toStringAsFixed(2)}',
                              bold: true,
                              color: primary,
                            ),
                            _pRow('Paid by', inv.paymentModes.toUpperCase()),
                            if (inv.dueAmount > 0)
                              _pRow(
                                'Balance due',
                                '$sym${inv.dueAmount.toStringAsFixed(2)}',
                                bold: true,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!isThermal && cfg.showSignature) ...[
                    const SizedBox(height: 16),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        children: [
                          Text(
                            'For ${biz.name}',
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Container(
                            width: 96,
                            height: 1,
                            color: Colors.black38,
                          ),
                          const SizedBox(height: 2),
                          const Text(
                            'Authorised signatory',
                            style: TextStyle(
                              fontSize: 8,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    cfg.footerNote,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 8.5,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Powered by KhataOne',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 7.5, color: Colors.black38),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pRow(String l, String r, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            l,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
              color: color,
            ),
          ),
          Text(
            r,
            style: TextStyle(
              fontSize: bold ? 9.5 : 8.5,
              fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
