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
    final savedVal = savedAsync.valueOrNull;
    if (savedVal != null) {
      _initDraftIfNeeded(savedVal);
    }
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
          final inv = widget.previewInvoice ?? buildSamplePreviewInvoice(biz);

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
              const SizedBox(height: 16),

              // Look Horizontal Gallery matching Khazana Preview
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
                            : switch (t.motif) {
                                InvoiceLookMotif.traditionalBoxed ||
                                InvoiceLookMotif.monochrome =>
                                  InvoiceLayoutStyle.a4Classic,
                                InvoiceLookMotif.grid ||
                                InvoiceLookMotif.bannerSplit ||
                                InvoiceLookMotif.compactTwoCol =>
                                  InvoiceLayoutStyle.a4Framed,
                                InvoiceLookMotif.solidBanner ||
                                InvoiceLookMotif.boldAccent =>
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
                            inv:
                                widget.previewInvoice ??
                                buildSamplePreviewInvoice(biz),
                            cfg: _effectiveDraft(),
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
                              : () => _sharePdf(
                                  biz,
                                  widget.previewInvoice ??
                                      buildSamplePreviewInvoice(biz),
                                ),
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
    final tint = look.isMonochrome
        ? const Color(0xFFF3F4F6)
        : (overrideColor != null
              ? Color.lerp(overrideColor!, Colors.white, 0.88)!
              : look.tint);
    final borderHighlight = selected ? primary : const Color(0xFFD5D9E6);

    return Container(
      width: 74,
      height: 94,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderHighlight, width: selected ? 2.2 : 1.0),
        boxShadow: selected
            ? [BoxShadow(color: primary.withOpacity(0.18), blurRadius: 8)]
            : null,
      ),
      child: CustomPaint(
        painter: _InvoiceWireframePainter(
          motif: look.motif,
          primary: primary,
          tint: tint,
          darkAccent: look.accent,
        ),
        size: const Size(64, 84),
      ),
    );
  }
}

class _InvoiceWireframePainter extends CustomPainter {
  final InvoiceLookMotif motif;
  final Color primary;
  final Color tint;
  final Color darkAccent;

  _InvoiceWireframePainter({
    required this.motif,
    required this.primary,
    required this.tint,
    required this.darkAccent,
  });

  @override
  void paint(Canvas canvas, Size s) {
    final pPrimary = Paint()..color = primary;
    final pTint = Paint()..color = tint;
    final pBlack = Paint()..color = const Color(0xFF1F2937);
    final pGrey = Paint()..color = const Color(0xFFD1D5DB);
    final pLightGrey = Paint()..color = const Color(0xFFE5E7EB);
    final pGold = Paint()..color = const Color(0xFFEAB308);
    final pStroke = Paint()
      ..color = const Color(0xFF1F2937)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85;
    final pPrimaryStroke = Paint()
      ..color = primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    void rRect(
      double x,
      double y,
      double w,
      double h,
      Paint p, {
      double r = 1.5,
    }) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r)),
        p,
      );
    }

    switch (motif) {
      case InvoiceLookMotif.grid:
        // Vertical shaded 4-col grid matching Image 5 #1
        canvas.drawRect(
          Rect.fromLTWH(2, 2, s.width - 4, 15),
          Paint()..color = const Color(0xFFF3F4F6),
        );
        canvas.drawRect(Rect.fromLTWH(2, 2, s.width - 4, 15), pStroke);
        canvas.drawRect(
          Rect.fromLTWH(2, 20, s.width - 4, s.height - 22),
          pStroke,
        );
        final colW = (s.width - 4) / 4;
        // Shaded col 2 & 4
        canvas.drawRect(
          Rect.fromLTWH(2 + colW * 2, 20, colW, s.height - 22),
          pTint,
        );
        canvas.drawRect(
          Rect.fromLTWH(2 + colW * 3, 20, colW, s.height - 22),
          pTint,
        );
        for (int i = 1; i < 4; i++) {
          canvas.drawLine(
            Offset(2 + colW * i, 20),
            Offset(2 + colW * i, s.height - 2),
            pStroke,
          );
        }
        canvas.drawLine(Offset(2, 27), Offset(s.width - 2, 27), pStroke);
        break;

      case InvoiceLookMotif.fresh:
        // Fresh matching Image 5 #2: logo badge + blue line + zebra rows + rounded pill total
        rRect(4, 3, 26, 2.5, pPrimary);
        rRect(4, 7.5, 16, 2, pGrey);
        rRect(40, 3, 20, 2.5, pGrey);
        rRect(2, 13, s.width - 4, 2, pPrimary);
        rRect(2, 18, s.width - 4, 11, pTint);
        rRect(4, 20.5, 22, 2, pPrimary);
        rRect(4, 24.5, 34, 2, pGrey);
        rRect(2, 33, s.width - 4, 3, pPrimary);
        rRect(4, 40, 44, 2.5, pLightGrey);
        rRect(2, 46, s.width - 4, 7, pTint);
        rRect(4, 56, 44, 2.5, pLightGrey);
        rRect(36, 66, 24, 9, pPrimaryStroke, r: 3.5);
        rRect(40, 69.5, 16, 2.2, pPrimary);
        break;

      case InvoiceLookMotif.bannerSplit:
        // Banner matching Image 5 #3: crisp split dual header boxes + framed lines
        canvas.drawRect(Rect.fromLTWH(2, 2, s.width - 4, 16), pStroke);
        canvas.drawRect(Rect.fromLTWH(2, 2, s.width - 4, 3.5), pPrimary);
        rRect(5, 8, 22, 2.5, pBlack);
        rRect(40, 8, 18, 2.5, pGrey);
        // 2 split party boxes
        final half = (s.width - 4) / 2;
        canvas.drawRect(Rect.fromLTWH(2, 18, half, 13), pStroke);
        canvas.drawRect(Rect.fromLTWH(2 + half, 18, half, 13), pStroke);
        rRect(5, 22, 16, 2, pGrey);
        rRect(5 + half, 22, 16, 2, pGrey);
        // Table lines + bottom box
        canvas.drawRect(Rect.fromLTWH(2, 34, s.width - 4, 28), pStroke);
        rRect(5, 39, 44, 2, pLightGrey);
        rRect(5, 45, 44, 2, pLightGrey);
        rRect(5, 51, 44, 2, pLightGrey);
        canvas.drawRect(Rect.fromLTWH(30, 66, s.width - 32, 12), pStroke);
        break;

      case InvoiceLookMotif.photoList:
        // Photo matching Image 5 #4: coloured square thumbnails beside each item
        rRect(2, 3, 24, 3, pBlack);
        rRect(46, 3, 14, 3, pPrimary);
        rRect(2, 10, s.width - 4, 4.5, pPrimary);
        for (int i = 0; i < 3; i++) {
          final y = 20.0 + i * 13.0;
          rRect(3, y, 7, 7, i == 1 ? pPrimary : pGold, r: 1.5);
          rRect(13, y + 1, 24, 2.5, pGrey);
          rRect(13, y + 5, 16, 2, pLightGrey);
          rRect(48, y + 2, 12, 2.5, pGrey);
        }
        rRect(38, 66, 22, 3.5, pPrimary);
        break;

      case InvoiceLookMotif.boldAccent:
        // Bold matching Image 4 #2: dark heavy block header + solid accent TOTAL badge
        rRect(4, 3, 18, 8, pBlack, r: 1);
        rRect(2, 14, 2, 8, pBlack);
        rRect(26, 5, 34, 3, pGrey);
        rRect(2, 24, s.width - 4, 2.5, pPrimary);
        for (int i = 0; i < 3; i++) {
          rRect(4, 32 + i * 8.0, 36, 2.5, pLightGrey);
          rRect(46, 32 + i * 8.0, 14, 2.5, pGrey);
        }
        rRect(34, 61, 26, 12, pPrimary, r: 3);
        rRect(38, 65.5, 18, 3, Paint()..color = Colors.white);
        break;

      case InvoiceLookMotif.doubleFrame:
        // Elegant matching Image 4 #3: refined thin rules + bold dark bottom line
        rRect(4, 5, 22, 2.5, pGrey);
        rRect(42, 5, 18, 2.5, pPrimary);
        canvas.drawLine(Offset(2, 13), Offset(s.width - 2, 13), pStroke);
        for (int i = 0; i < 4; i++) {
          rRect(4, 22 + i * 8.0, 32, 2, pLightGrey);
          rRect(46, 22 + i * 8.0, 14, 2, pLightGrey);
        }
        rRect(4, 62, 20, 3, pLightGrey);
        rRect(40, 66, 20, 4, pBlack);
        break;

      case InvoiceLookMotif.compactTwoCol:
        // Compact matching Image 4 #4: high-density two-column rows
        rRect(2, 4, 22, 3, pBlack);
        rRect(2, 9, s.width - 4, 1.5, pBlack);
        for (int i = 0; i < 7; i++) {
          final y = 16.0 + i * 6.5;
          rRect(3, y, 28, 2, pGrey);
          rRect(46, y, 14, 2, pLightGrey);
        }
        rRect(38, 66, 22, 3.5, pBlack);
        break;

      case InvoiceLookMotif.traditionalBoxed:
        // Traditional Tally boxed grid matching Image 3 #2 & Image 4 #5
        canvas.drawRect(
          Rect.fromLTWH(2, 2, s.width - 4, s.height - 4),
          pStroke,
        );
        canvas.drawLine(Offset(2, 18), Offset(s.width - 2, 18), pStroke);
        canvas.drawLine(
          Offset(s.width / 2, 2),
          Offset(s.width / 2, 28),
          pStroke,
        );
        canvas.drawLine(Offset(2, 28), Offset(s.width - 2, 28), pStroke);
        // Column lines down the table
        canvas.drawLine(Offset(14, 28), Offset(14, s.height - 14), pStroke);
        canvas.drawLine(Offset(38, 28), Offset(38, s.height - 14), pStroke);
        canvas.drawLine(Offset(50, 28), Offset(50, s.height - 14), pStroke);
        canvas.drawLine(
          Offset(2, s.height - 14),
          Offset(s.width - 2, s.height - 14),
          pStroke,
        );
        rRect(6, 7, 18, 2.5, pBlack);
        rRect(s.width / 2 + 4, 7, 16, 2.5, pBlack);
        break;

      case InvoiceLookMotif.shopBill:
        // Shop bill matching Image 3 #3: cash memo top lines + double indigo total bars
        rRect(14, 4, 36, 3, pGrey);
        rRect(4, 11, s.width - 8, 1.2, pGrey);
        for (int i = 0; i < 4; i++) {
          rRect(4, 17 + i * 7.5, 30, 2.2, pLightGrey);
          rRect(46, 17 + i * 7.5, 14, 2.2, pLightGrey);
        }
        rRect(4, 52, s.width - 8, 4.5, pPrimary);
        rRect(4, 59, 28, 3, pPrimary);
        rRect(40, 59, 20, 4.5, pPrimary);
        rRect(42, 66, 18, 2.5, pGrey);
        break;

      case InvoiceLookMotif.wholesaleDashed:
        // Wholesale matching Image 3 #4: top indigo bar + dashed rows + left summary box
        rRect(2, 3, s.width - 4, 5, pPrimary);
        rRect(4, 11, 22, 2, pGrey);
        rRect(2, 16, s.width - 4, 6, pTint);
        for (int i = 0; i < 4; i++) {
          rRect(4, 26 + i * 6.5, 28, 2, pLightGrey);
          rRect(44, 26 + i * 6.5, 16, 2, pLightGrey);
        }
        canvas.drawRect(Rect.fromLTWH(4, 56, 30, 12), pStroke);
        rRect(7, 60, 22, 2.5, pGrey);
        rRect(40, 62, 20, 3.5, pPrimary);
        break;

      case InvoiceLookMotif.monochrome:
        // Black & white matching Image 3 #5: thick stark black top rules + sharp double bottom bars
        rRect(3, 3, 24, 3.5, pBlack);
        rRect(3, 9, s.width - 6, 2, pBlack);
        for (int i = 0; i < 6; i++) {
          final y = 16.0 + i * 6.8;
          rRect(3, y, 34, 2.2, pGrey);
          rRect(44, y, 16, 2.2, pLightGrey);
        }
        rRect(36, 62, 24, 4, pBlack);
        rRect(36, 69, 24, 4, pBlack);
        break;

      case InvoiceLookMotif.classicHeader:
        rRect(4, 4, 24, 3.5, pBlack);
        rRect(42, 4, 18, 3, pPrimary);
        canvas.drawLine(Offset(2, 12), Offset(s.width - 2, 12), pPrimaryStroke);
        rRect(2, 18, s.width - 4, 6, pTint);
        for (int i = 0; i < 4; i++) {
          rRect(4, 28 + i * 8.0, 32, 2.2, pLightGrey);
          rRect(46, 28 + i * 8.0, 14, 2.2, pGrey);
        }
        rRect(38, 66, 22, 4, pPrimary);
        break;

      case InvoiceLookMotif.clean:
        rRect(4, 5, 22, 3, pBlack);
        rRect(46, 5, 14, 3, pGrey);
        rRect(
          2,
          13,
          s.width - 4,
          1.5,
          Paint()..color = const Color(0xFFE5E7EB),
        );
        for (int i = 0; i < 4; i++) {
          rRect(4, 21 + i * 8.5, 34, 2, pLightGrey);
          rRect(48, 21 + i * 8.5, 12, 2, pLightGrey);
        }
        rRect(38, 66, 22, 3.5, pBlack);
        break;

      default:
        // Modern / Boutique motifs: rounded top banner + tinted table + accent footer
        rRect(2, 2, s.width - 4, 15, pPrimary, r: 3);
        rRect(6, 6, 22, 2.5, Paint()..color = Colors.white);
        rRect(42, 6, 14, 2.5, Paint()..color = Colors.white70);
        rRect(4, 22, 26, 2.5, pGrey);
        rRect(2, 29, s.width - 4, 5.5, pPrimary, r: 1);
        for (int i = 0; i < 3; i++) {
          rRect(4, 39 + i * 7.5, 32, 2.5, pLightGrey);
          rRect(46, 39 + i * 7.5, 14, 2.5, pLightGrey);
        }
        rRect(38, 67, 22, 4.5, pPrimary, r: 2);
    }
  }

  @override
  bool shouldRepaint(covariant _InvoiceWireframePainter old) =>
      old.motif != motif || old.primary != primary || old.tint != tint;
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
        look.motif == InvoiceLookMotif.boldAccent ||
        (look.motif == InvoiceLookMotif.accentBar &&
            cfg.layout == InvoiceLayoutStyle.a4Modern);
    final isBoldDarkHeader = look.motif == InvoiceLookMotif.boldAccent;
    final isClassic =
        cfg.layout == InvoiceLayoutStyle.a4Classic ||
        look.motif == InvoiceLookMotif.traditionalBoxed ||
        look.motif == InvoiceLookMotif.monochrome;
    final isFramed =
        cfg.layout == InvoiceLayoutStyle.a4Framed ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.bannerSplit ||
        look.motif == InvoiceLookMotif.compactTwoCol;
    final isGrid =
        isClassic ||
        look.motif == InvoiceLookMotif.grid ||
        look.motif == InvoiceLookMotif.bannerSplit ||
        look.motif == InvoiceLookMotif.checker;
    final isPhoto = look.motif == InvoiceLookMotif.photoList;
    final isFresh = look.motif == InvoiceLookMotif.fresh;
    final isDoubleFrame = look.motif == InvoiceLookMotif.doubleFrame;
    final isPillHeader =
        look.motif == InvoiceLookMotif.pillHeader ||
        look.motif == InvoiceLookMotif.shopBill;
    final totalQty = inv.items.fold<double>(0, (s, e) => s + e.qty);
    final totalQtyStr = totalQty % 1 == 0
        ? totalQty.toInt().toString()
        : totalQty.toStringAsFixed(1);
    final hasLogo = biz.logoPath.trim().isNotEmpty;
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
          color: look.motif == InvoiceLookMotif.traditionalBoxed
              ? Colors.black87
              : const Color(0xFFE0E3EE),
          width: look.motif == InvoiceLookMotif.traditionalBoxed ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.all(isThermal ? 14 : 16),
        child: DefaultTextStyle(
          style: TextStyle(
            color: Colors.black87,
            fontSize: 10.5,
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
                      child: SafeShopLogo(
                        logoPath: biz.logoPath,
                        width: 38,
                        height: 38,
                        fit: BoxFit.cover,
                        fallback: const SizedBox.shrink(),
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
                    style: const TextStyle(fontSize: 9, color: Colors.black54),
                  ),
                const SizedBox(height: 6),
                const Text(
                  'TAX INVOICE',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 11),
                ),
                const Divider(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Bill No: ${inv.billNo}',
                      style: const TextStyle(fontSize: 9.5),
                    ),
                    Text('Date: $dtStr', style: const TextStyle(fontSize: 9.5)),
                  ],
                ),
                Text(
                  'Customer: ${inv.partyName}',
                  style: const TextStyle(fontSize: 9.5),
                ),
                const Divider(height: 12),
              ] else ...[
                Container(
                  padding: EdgeInsets.all(isBanner || isPillHeader ? 12 : 8),
                  decoration: BoxDecoration(
                    color: isBoldDarkHeader
                        ? const Color(0xFF111827)
                        : (isBanner ? primary : (isPillHeader ? tint : null)),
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
                          child: SafeShopLogo(
                            logoPath: biz.logoPath,
                            fit: BoxFit.cover,
                            fallback: const SizedBox.shrink(),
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
                              color: isBanner ? Colors.white70 : Colors.black87,
                            ),
                          ),
                          Text(
                            'Date $dtStr',
                            style: TextStyle(
                              fontSize: 8,
                              color: isBanner ? Colors.white70 : Colors.black54,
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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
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
                    color:
                        (look.motif == InvoiceLookMotif.grid || isFresh) &&
                            i.isOdd
                        ? tint.withOpacity(0.55)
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
                        isPhoto
                            ? Container(
                                width: 14,
                                height: 14,
                                margin: const EdgeInsets.only(right: 4),
                                decoration: BoxDecoration(
                                  color: i.isEven
                                      ? primary.withOpacity(0.85)
                                      : const Color(0xFFEAB308),
                                  borderRadius: BorderRadius.circular(3),
                                ),
                              )
                            : SizedBox(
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
                        Padding(
                          padding: const EdgeInsets.only(bottom: 2),
                          child: Text(
                            'Items: ${inv.items.length} · Qty: $totalQtyStr',
                            style: const TextStyle(
                              fontSize: 7.5,
                              color: Colors.black54,
                            ),
                          ),
                        ),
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
                        if (isBoldDarkHeader || isFresh)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isBoldDarkHeader ? primary : tint,
                              borderRadius: BorderRadius.circular(6),
                              border: isFresh
                                  ? Border.all(color: primary, width: 1)
                                  : null,
                            ),
                            child: _pRow(
                              'TOTAL',
                              '$sym${inv.grandTotal.toStringAsFixed(2)}',
                              bold: true,
                              color: isBoldDarkHeader ? Colors.white : primary,
                            ),
                          )
                        else
                          _pRow(
                            'TOTAL',
                            '$sym${inv.grandTotal.toStringAsFixed(2)}',
                            bold: true,
                            color: Colors.black87,
                          ),
                        _pRow('Paid by', formatPaymentLabel(inv.paymentModes)),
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
                      Container(width: 96, height: 1, color: Colors.black38),
                      const SizedBox(height: 2),
                      const Text(
                        'Authorised signatory',
                        style: TextStyle(fontSize: 8, color: Colors.black54),
                      ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: isThermal ? 10 : 34),
              Text(
                cfg.footerNote,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 8.5, color: Colors.black54),
              ),
            ],
          ),
        ),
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
