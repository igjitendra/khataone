import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

const List<Color> presetInvoiceColors = [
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

/// Opens the shared Accent Colour swatch + hex editor bottom sheet.
Future<void> showTemplateColorPickerSheet({
  required BuildContext context,
  required InvoiceTemplateConfig cfg,
  required ValueChanged<int?> onPickColor,
}) async {
  final hexCtrl = TextEditingController(text: cfg.effectiveColorHex);
  String? hexError;
  await showModalBottomSheet<void>(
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
                      onPickColor(null);
                      Navigator.pop(ctx);
                    },
                    child: const Text('Theme Default'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final col in presetInvoiceColors)
                    InkWell(
                      onTap: () {
                        onPickColor(col.toARGB32());
                        Navigator.pop(ctx);
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        width: 40,
                        height: 40,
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
                              color: col.withOpacity(0.28),
                              blurRadius: 6,
                            ),
                          ],
                        ),
                        child: cfg.effectivePrimary.toARGB32() == col.toARGB32()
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
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                    ),
                    onPressed: () {
                      final parsed = InvoiceTemplateConfig.parseHexColor(
                        hexCtrl.text,
                      );
                      if (parsed == null) {
                        setSheet(() => hexError = 'Enter 6-digit hex');
                        return;
                      }
                      onPickColor(parsed.toARGB32());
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
  hexCtrl.dispose();
}

/// Khazana-style Templates Modal Bottom Sheet (Screenshots 2-5):
/// Live preview + Colour bar + Look horizontal strip + Done CTA (100% free & unlocked).
Future<void> showTemplatesModalSheet({
  required BuildContext context,
  required WidgetRef ref,
  InvoiceRecord? previewInvoice,
  InvoiceExtraMeta extraMeta = const InvoiceExtraMeta(),
}) async {
  final saved =
      ref.read(invoiceTemplateProvider).valueOrNull ??
      const InvoiceTemplateConfig();
  final biz =
      ref.read(businessProvider).valueOrNull ??
      const BusinessProfile(id: 'local', name: 'My Shop');
  final s = ref.read(stringsProvider);
  final inv = previewInvoice ?? buildSamplePreviewInvoice(biz);

  var draft = saved.isThermalPaper
      ? saved.copyWith(paperSize: 'a4', layout: InvoiceLayoutStyle.a4Modern)
      : saved;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final sheetBg = isDark ? KhataColors.darkSurface : Colors.white;
      return StatefulBuilder(
        builder: (ctx, setSheet) => DraggableScrollableSheet(
          initialChildSize: 0.90,
          minChildSize: 0.65,
          maxChildSize: 0.95,
          expand: false,
          builder: (_, scrollCtrl) => Container(
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isDark ? Colors.white24 : const Color(0xFFD5D9E4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          s.isHi ? 'टेम्पलेट्स' : 'Templates',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => Navigator.pop(ctx),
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
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1A1E2E)
                              : const Color(0xFFF3F4F8),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxHeight: draft.isThermalPaper
                                  ? 420
                                  : (MediaQuery.sizeOf(ctx).height * 0.43)
                                        .clamp(280.0, 390.0),
                            ),
                            child: LiveInvoicePaperPreview(
                              biz: biz,
                              inv: inv,
                              cfg: draft,
                              extraMeta: extraMeta,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: () => showTemplateColorPickerSheet(
                          context: ctx,
                          cfg: draft,
                          onPickColor: (val) => setSheet(
                            () => draft = val == null
                                ? draft.copyWith(clearCustomColor: true)
                                : draft.copyWith(customColorValue: val),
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
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: draft.effectivePrimary,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  draft.effectiveColorHex,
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
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 124,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: invoiceLookThemes.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 12),
                          itemBuilder: (_, idx) {
                            final t = invoiceLookThemes[idx];
                            final selected = draft.lookId == t.id;
                            final thumbColor = t.isMonochrome
                                ? null
                                : (draft.customColorValue != null
                                      ? Color(draft.customColorValue!)
                                      : null);
                            return InkWell(
                              onTap: () => setSheet(() {
                                draft = draft.copyWith(
                                  lookId: t.id,
                                  layout: layoutForLookMotif(t.motif),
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
                    ],
                  ),
                ),
                Container(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    12 + MediaQuery.of(ctx).padding.bottom,
                  ),
                  decoration: BoxDecoration(
                    color: sheetBg,
                    border: Border(
                      top: BorderSide(
                        color: isDark
                            ? KhataColors.darkBorder
                            : KhataColors.lightBorder,
                      ),
                    ),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: KhataColors.brandIndigo,
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () async {
                        await ref
                            .read(invoiceTemplateProvider.notifier)
                            .saveConfig(draft);
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: Text(
                        s.isHi ? 'लागू करें (Done)' : 'Done',
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

/// Maps a visual look motif to its natural default paper structure.
InvoiceLayoutStyle layoutForLookMotif(InvoiceLookMotif motif) {
  return switch (motif) {
    InvoiceLookMotif.traditionalBoxed ||
    InvoiceLookMotif.monochrome => InvoiceLayoutStyle.a4Classic,
    InvoiceLookMotif.grid ||
    InvoiceLookMotif.bannerSplit ||
    InvoiceLookMotif.compactTwoCol => InvoiceLayoutStyle.a4Framed,
    InvoiceLookMotif.solidBanner ||
    InvoiceLookMotif.boldAccent => InvoiceLayoutStyle.a4Banner,
    _ => InvoiceLayoutStyle.a4Modern,
  };
}

class MiniTemplateThumbnail extends StatelessWidget {
  final InvoiceLookTheme look;
  final bool selected;
  final Color? overrideColor;
  final double width;
  final double height;

  const MiniTemplateThumbnail({
    super.key,
    required this.look,
    required this.selected,
    this.overrideColor,
    this.width = 74,
    this.height = 94,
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
    final borderHighlight = selected
        ? KhataColors.brandIndigo
        : const Color(0xFFD5D9E6);

    return Container(
      width: width,
      height: height,
      padding: EdgeInsets.all(width < 52 ? 3 : 5),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(width < 52 ? 7 : 10),
        border: Border.all(color: borderHighlight, width: selected ? 2.2 : 1.0),
        boxShadow: selected
            ? [BoxShadow(color: primary.withOpacity(0.18), blurRadius: 8)]
            : null,
      ),
      child: CustomPaint(
        painter: InvoiceWireframePainter(
          motif: look.motif,
          primary: primary,
          tint: tint,
          darkAccent: look.accent,
        ),
        size: Size(width - 10, height - 10),
      ),
    );
  }
}

class InvoiceWireframePainter extends CustomPainter {
  final InvoiceLookMotif motif;
  final Color primary;
  final Color tint;
  final Color darkAccent;

  InvoiceWireframePainter({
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
        rRect(4, 3, 26, 2.5, pPrimary);
        rRect(4, 7.5, 16, 2, pGrey);
        rRect(40, 3, 20, 2.5, pGrey);
        rRect(2, 13, s.width - 4, 2, pPrimary);
        rRect(2, 18, s.width - 4, 11, pTint);
        rRect(4, 20.5, 22, 2, pPrimary);
        rRect(4, 24.5, 14, 1.8, pGrey);
        for (int i = 0; i < 3; i++) {
          rRect(4, 34 + i * 8.5, 34, 2.5, pLightGrey);
          rRect(46, 34 + i * 8.5, 14, 2.5, pLightGrey);
        }
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(38, 66, 22, 8),
            const Radius.circular(3),
          ),
          pTint,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(38, 66, 22, 8),
            const Radius.circular(3),
          ),
          pPrimaryStroke,
        );
        break;

      case InvoiceLookMotif.bannerSplit:
        rRect(2, 2, s.width - 4, 14, pBlack);
        rRect(5, 5, 18, 2.5, Paint()..color = Colors.white);
        rRect(40, 5, 18, 2.5, Paint()..color = Colors.white70);
        rRect(2, 20, s.width - 4, s.height - 22, Paint()..color = Colors.white);
        canvas.drawRect(Rect.fromLTWH(2, 20, s.width - 4, 52), pStroke);
        rRect(4, 24, s.width - 8, 5, pTint);
        for (int i = 0; i < 4; i++) {
          rRect(5, 33 + i * 7.5, 28, 2.2, pGrey);
          rRect(45, 33 + i * 7.5, 12, 2.2, pGrey);
        }
        break;

      case InvoiceLookMotif.photoList:
        rRect(2, 2, s.width - 4, 2.5, pPrimary);
        rRect(4, 8, 20, 3, pBlack);
        rRect(42, 8, 16, 3, pGrey);
        for (int i = 0; i < 4; i++) {
          final y = 18 + i * 11.5;
          rRect(4, y, 7, 7, i.isEven ? pPrimary : pGold, r: 1.5);
          rRect(14, y + 1, 24, 2.2, pGrey);
          rRect(14, y + 4.5, 14, 1.5, pLightGrey);
          rRect(46, y + 2, 12, 2.5, pBlack);
        }
        rRect(36, 68, 24, 4, pPrimary);
        break;

      case InvoiceLookMotif.boldAccent:
        rRect(2, 2, s.width - 4, 15, Paint()..color = darkAccent);
        rRect(5, 6, 22, 3, Paint()..color = Colors.white);
        rRect(4, 22, s.width - 8, 5, pPrimary);
        for (int i = 0; i < 3; i++) {
          rRect(4, 32 + i * 8, 32, 2.5, pLightGrey);
          rRect(46, 32 + i * 8, 12, 2.5, pLightGrey);
        }
        rRect(36, 63, 24, 8, pPrimary);
        break;

      case InvoiceLookMotif.doubleFrame:
        canvas.drawRect(Rect.fromLTWH(2, 2, s.width - 4, 2.5), pPrimary);
        rRect(16, 8, 32, 3, pBlack);
        rRect(22, 13, 20, 2, pGrey);
        rRect(4, 22, s.width - 8, 1.2, pGrey);
        for (int i = 0; i < 4; i++) {
          rRect(4, 28 + i * 8, 30, 2.2, pLightGrey);
          rRect(46, 28 + i * 8, 12, 2.2, pGrey);
        }
        rRect(40, 68, 18, 3, pBlack);
        break;

      case InvoiceLookMotif.compactTwoCol:
        rRect(4, 4, 24, 2.5, pBlack);
        rRect(44, 4, 16, 2.5, pPrimary);
        rRect(4, 11, s.width - 8, 2, pGrey);
        rRect(4, 17, 25, 18, pLightGrey);
        rRect(33, 17, 27, 18, pLightGrey);
        for (int i = 0; i < 3; i++) {
          rRect(4, 41 + i * 7, 32, 2, pLightGrey);
          rRect(46, 41 + i * 7, 14, 2, pGrey);
        }
        rRect(38, 66, 22, 4, pPrimary);
        break;

      case InvoiceLookMotif.traditionalBoxed:
        canvas.drawRect(
          Rect.fromLTWH(2, 2, s.width - 4, s.height - 4),
          pStroke,
        );
        canvas.drawLine(Offset(2, 17), Offset(s.width - 2, 17), pStroke);
        canvas.drawLine(Offset(2, 33), Offset(s.width - 2, 33), pStroke);
        canvas.drawLine(Offset(31, 17), Offset(31, 56), pStroke);
        canvas.drawLine(Offset(46, 33), Offset(46, 56), pStroke);
        canvas.drawLine(Offset(2, 56), Offset(s.width - 2, 56), pStroke);
        rRect(5, 6, 20, 3, pBlack);
        rRect(42, 6, 16, 2.5, pGrey);
        break;

      case InvoiceLookMotif.shopBill:
        rRect(6, 4, s.width - 12, 12, pTint, r: 6);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(6, 4, s.width - 12, 12),
            const Radius.circular(6),
          ),
          pPrimaryStroke,
        );
        rRect(18, 8.5, 28, 3, pPrimary);
        for (int i = 0; i < 4; i++) {
          rRect(4, 23 + i * 8, 32, 2.2, pLightGrey);
          rRect(46, 23 + i * 8, 12, 2.2, pGrey);
        }
        rRect(16, 62, 32, 6, pPrimary, r: 3);
        break;

      case InvoiceLookMotif.wholesaleDashed:
        rRect(4, 4, 26, 3, pBlack);
        rRect(42, 4, 18, 3, pPrimary);
        rRect(2, 12, s.width - 4, 6, pTint);
        for (int i = 0; i < 4; i++) {
          rRect(4, 23 + i * 8, 34, 2.5, pLightGrey);
          rRect(48, 23 + i * 8, 12, 2.5, pGrey);
        }
        rRect(38, 66, 22, 4, pBlack);
        break;

      case InvoiceLookMotif.monochrome:
        rRect(4, 4, 22, 3.5, pBlack);
        rRect(44, 4, 16, 3, pBlack);
        rRect(2, 13, s.width - 4, 3.5, pBlack);
        for (int i = 0; i < 4; i++) {
          rRect(4, 22 + i * 8, 32, 2.5, pLightGrey);
          rRect(46, 22 + i * 8, 14, 2.5, pGrey);
        }
        rRect(40, 62, 20, 4, pBlack);
        rRect(40, 69, 20, 3.5, pBlack);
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
  bool shouldRepaint(covariant InvoiceWireframePainter old) =>
      old.motif != motif || old.primary != primary || old.tint != tint;
}

/// Complete live paper invoice preview matching Khazana Screenshots 2-5
/// (`Modern`, `Grid`, `Traditional`, `Black & white`, plus `Minimal`, `Classic`, `Fresh`, etc.).
class LiveInvoicePaperPreview extends StatelessWidget {
  final BusinessProfile biz;
  final InvoiceRecord inv;
  final InvoiceTemplateConfig cfg;
  final InvoiceExtraMeta extraMeta;

  const LiveInvoicePaperPreview({
    super.key,
    required this.biz,
    required this.inv,
    required this.cfg,
    this.extraMeta = const InvoiceExtraMeta(),
  });

  String _headingText() {
    switch (inv.docType) {
      case 'estimate':
        return 'ESTIMATE';
      case 'proforma':
        return 'PROFORMA INVOICE';
      case 'sale_order':
        return 'SALE ORDER';
      case 'challan':
        return 'DELIVERY CHALLAN';
      case 'return':
        return 'CREDIT NOTE';
      default:
        return biz.taxMode == TaxMode.none ? 'BILL OF SUPPLY' : 'TAX INVOICE';
    }
  }

  String _fmtDate(int ms) =>
      DateFormat('MMM d, yyyy').format(DateTime.fromMillisecondsSinceEpoch(ms));

  String _fmtNum(double v) => v.toStringAsFixed(2);

  double get _fs =>
      cfg.isThermalPaper ? 1.0 : (cfg.paperSize == 'a5' ? 0.88 : 1.0);

  ({double cgst, double sgst, double igst, String? rateLabel}) _gstSplit() {
    double cgst = 0;
    double sgst = 0;
    double igst = 0;
    final rates = <double>{};
    for (final it in inv.items) {
      cgst += it.cgst;
      sgst += it.sgst;
      igst += it.igst;
      if (it.taxRate > 0) rates.add(it.taxRate);
    }
    if (cgst == 0 && sgst == 0 && igst == 0 && inv.taxTotal > 0) {
      cgst = inv.taxTotal / 2;
      sgst = inv.taxTotal / 2;
    }
    String? rateLabel;
    if (rates.length == 1) {
      final r = rates.first;
      rateLabel = r % 1 == 0 ? '${r.toInt()}%' : '${r.toStringAsFixed(1)}%';
    }
    return (cgst: cgst, sgst: sgst, igst: igst, rateLabel: rateLabel);
  }

  String _halfRateLabel(String? fullLabel) {
    if (fullLabel == null) return '';
    final raw = double.tryParse(fullLabel.replaceAll('%', ''));
    if (raw == null || raw <= 0) return '';
    final half = raw / 2;
    return half % 1 == 0 ? ' ${half.toInt()}%' : ' ${half.toStringAsFixed(1)}%';
  }

  /// Generates consistent Subtotal, Discount, CGST/SGST or IGST, and Round off rows.
  List<Widget> _buildSummaryChargeRows(
    String sym, {
    bool showCurrency = true,
    bool useTaxableLabel = false,
    bool includeTax = true,
    double fontSize = 10.0,
    double boldSize = 11.5,
  }) {
    final cur = showCurrency ? sym : '';
    final split = _gstSplit();
    final rows = <Widget>[
      _pRow(
        useTaxableLabel && inv.taxTotal > 0 ? 'Taxable value' : 'Subtotal',
        '$cur${_fmtNum(inv.subtotal)}',
        fontSize: fontSize,
        boldSize: boldSize,
      ),
    ];
    if (inv.discountTotal > 0.004) {
      rows.add(
        _pRow(
          'Discount',
          '-$cur${_fmtNum(inv.discountTotal)}',
          fontSize: fontSize,
          boldSize: boldSize,
        ),
      );
    }
    if (includeTax && cfg.showTaxBreakup && inv.taxTotal > 0.004) {
      if (split.igst > 0.004) {
        final suf = split.rateLabel != null ? ' ${split.rateLabel}' : '';
        rows.add(
          _pRow(
            'IGST$suf',
            '$cur${_fmtNum(split.igst)}',
            fontSize: fontSize,
            boldSize: boldSize,
          ),
        );
      } else {
        final half = _halfRateLabel(split.rateLabel);
        rows.addAll([
          _pRow(
            'CGST$half',
            '$cur${_fmtNum(split.cgst)}',
            fontSize: fontSize,
            boldSize: boldSize,
          ),
          _pRow(
            'SGST$half',
            '$cur${_fmtNum(split.sgst)}',
            fontSize: fontSize,
            boldSize: boldSize,
          ),
        ]);
      }
    }
    if (inv.roundOff.abs() >= 0.005) {
      final sign = inv.roundOff >= 0 ? '+' : '-';
      rows.add(
        _pRow(
          'Round off',
          '$sign$cur${_fmtNum(inv.roundOff.abs())}',
          fontSize: fontSize,
          boldSize: boldSize,
        ),
      );
    }
    return rows;
  }

  /// Draws continuous vertical column dividers in sparse boxed/grid A4/A5 tables.
  Widget _buildVerticalFillerColumns(
    List<({int flex, Color? bg, bool showRight})> cols,
    Color borderCol,
  ) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 28),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in cols)
            Expanded(
              flex: c.flex,
              child: Container(
                decoration: BoxDecoration(
                  color: c.bg,
                  border: c.showRight
                      ? Border(right: BorderSide(color: borderCol))
                      : null,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sym = biz.currencySymbol;
    final look = cfg.look;
    final primary = cfg.effectivePrimary;
    final accent = cfg.effectiveAccent;
    final tint = cfg.effectiveTint;
    final isThermal = cfg.isThermalPaper;
    final isA5 = cfg.paperSize == 'a5';

    final isGridLayout = look.motif == InvoiceLookMotif.grid;
    final isTraditionalLayout = look.motif == InvoiceLookMotif.traditionalBoxed;
    final isMonochromeLayout = look.motif == InvoiceLookMotif.monochrome;
    final isBanner =
        !isGridLayout &&
        !isTraditionalLayout &&
        !isMonochromeLayout &&
        (cfg.layout == InvoiceLayoutStyle.a4Banner ||
            look.motif == InvoiceLookMotif.solidBanner ||
            look.motif == InvoiceLookMotif.boldAccent ||
            (look.motif == InvoiceLookMotif.accentBar &&
                cfg.layout == InvoiceLayoutStyle.a4Modern));
    final isBoldDarkHeader = look.motif == InvoiceLookMotif.boldAccent;
    final isClassic =
        look.motif == InvoiceLookMotif.classicHeader ||
        cfg.layout == InvoiceLayoutStyle.a4Classic;
    final isMinimal = look.motif == InvoiceLookMotif.clean;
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
    final dtStr = _fmtDate(extraMeta.invoiceDateMs ?? inv.createdAt);
    final dueStr = extraMeta.dueDateMs != null
        ? _fmtDate(extraMeta.dueDateMs!)
        : '';
    final taxRates = computeTaxRateSummaries(inv.items);
    final hsnRows = computeHsnSummaries(inv.items);

    final upiData = biz.upiId.isNotEmpty
        ? KhataOfflineDb.instance.native.buildUpiQr(
            biz.upiId,
            biz.name,
            inv.grandTotal,
            inv.billNo,
          )
        : '';

    final bodyContent = isThermal
        ? _buildThermalBody(sym, dtStr, totalQtyStr, hasLogo, upiData)
        : (isTraditionalLayout
              ? _buildTraditionalBoxed(
                  sym,
                  dtStr,
                  dueStr,
                  primary,
                  tint,
                  hasLogo,
                  upiData,
                  totalQtyStr,
                  hsnRows,
                )
              : (isGridLayout
                    ? _buildGridLayout(
                        sym,
                        dtStr,
                        dueStr,
                        primary,
                        tint,
                        hasLogo,
                        upiData,
                        totalQtyStr,
                      )
                    : _buildModernOrClean(
                        sym: sym,
                        dtStr: dtStr,
                        dueStr: dueStr,
                        primary: isMonochromeLayout
                            ? const Color(0xFF111827)
                            : primary,
                        accent: isMonochromeLayout
                            ? const Color(0xFF111827)
                            : accent,
                        tint: isMonochromeLayout
                            ? const Color(0xFFF3F4F6)
                            : tint,
                        isBanner: isBanner,
                        isBoldDarkHeader: isBoldDarkHeader,
                        isClassic: isClassic,
                        isMinimal: isMinimal,
                        isFresh: isFresh,
                        isDoubleFrame: isDoubleFrame,
                        isPillHeader: isPillHeader,
                        isMonochrome: isMonochromeLayout,
                        hasLogo: hasLogo,
                        upiData: upiData,
                        totalQtyStr: totalQtyStr,
                        taxRates: taxRates,
                      )));

    if (isThermal) {
      return Center(
        child: SizedBox(
          width: cfg.paperSize == '58mm' ? 215.0 : 260.0,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFE0E3EE), width: 1.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.07),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: DefaultTextStyle(
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 9.5,
                  fontFamily: 'monospace',
                ),
                child: bodyContent,
              ),
            ),
          ),
        ),
      );
    }

    // Standard 72-dpi PostScript points: A4 = 595x842 (210/297), A5 = 420x595 (148/210)
    final double canvasW = isA5 ? 420.0 : 595.0;
    final double canvasH = isA5 ? 595.0 : 842.0;
    final double paperPad = isA5 ? 16.0 : 24.0;

    return Center(
      child: InteractiveViewer(
        minScale: 1.0,
        maxScale: 3.0,
        panEnabled: false,
        child: FittedBox(
          fit: BoxFit.contain,
          alignment: Alignment.topCenter,
          child: Container(
            width: canvasW,
            constraints: BoxConstraints(minHeight: canvasH),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFDDE1ED), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.08),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: IntrinsicHeight(
              child: Padding(
                padding: EdgeInsets.all(paperPad),
                child: DefaultTextStyle(
                  style: TextStyle(
                    color: Colors.black87,
                    fontSize: 10.5 * _fs,
                    fontFamily: 'Inter',
                  ),
                  child: bodyContent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildThermalBody(
    String sym,
    String dtStr,
    String totalQtyStr,
    bool hasLogo,
    String upiData,
  ) {
    final timeStr = DateFormat('h:mm a')
        .format(DateTime.fromMillisecondsSinceEpoch(inv.createdAt))
        .toLowerCase();
    final shortDate = DateFormat('dd/MM/yy').format(
      DateTime.fromMillisecondsSinceEpoch(
        extraMeta.invoiceDateMs ?? inv.createdAt,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasLogo) ...[
          Center(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SafeShopLogo(
                logoPath: biz.logoPath,
                width: 34,
                height: 34,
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
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        if (biz.address.isNotEmpty)
          Text(
            biz.address,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, color: Colors.black54),
          ),
        if (biz.phone.isNotEmpty)
          Text(
            'Ph: ${biz.phone}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 9, color: Colors.black54),
          ),
        if (cfg.showGstin && biz.gstin.isNotEmpty)
          Text(
            'GSTIN: ${biz.gstin}',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8.5, color: Colors.black54),
          ),
        const SizedBox(height: 4),
        Text(
          _headingText(),
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 10.5),
        ),
        const Divider(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Bill No: ${inv.billNo}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: cfg.paperSize == '58mm' ? 7.8 : 8.5),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'Date: $shortDate',
              style: TextStyle(fontSize: cfg.paperSize == '58mm' ? 7.8 : 8.5),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: Text(
                'Time: $timeStr',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: cfg.paperSize == '58mm' ? 7.8 : 8.5),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'Items: ${inv.items.length}',
              style: TextStyle(fontSize: cfg.paperSize == '58mm' ? 7.8 : 8.5),
            ),
          ],
        ),
        if (inv.partyName.isNotEmpty && inv.partyName != 'Walk-in Customer')
          Text(
            'Customer: ${inv.partyName}',
            style: const TextStyle(fontSize: 8.5),
          ),
        if (biz.taxMode == TaxMode.indiaGst)
          const Text(
            'Reverse charge: No',
            style: TextStyle(fontSize: 8.5, color: Colors.black54),
          ),
        const Divider(height: 10, thickness: 1, color: Colors.black87),
        const Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                'Item',
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                'Qty',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Amount',
                textAlign: TextAlign.right,
                style: TextStyle(fontSize: 8.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        const Divider(height: 8, thickness: 0.8, color: Colors.black87),
        for (final it in inv.items)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              children: [
                Expanded(
                  flex: 5,
                  child: Text(
                    it.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 8.5),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    it.qty.toStringAsFixed(it.qty % 1 == 0 ? 0 : 1),
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 8.5),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    _fmtNum(it.lineTotal),
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const Divider(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Text(
                'Total Qty: $totalQtyStr',
                style: const TextStyle(fontSize: 8, color: Colors.black54),
              ),
            ),
            Expanded(
              flex: 7,
              child: Column(
                children: _buildSummaryChargeRows(
                  sym,
                  showCurrency: false,
                  useTaxableLabel: true,
                  fontSize: 8.0,
                  boldSize: 9.0,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 10, thickness: 1, color: Colors.black87),
        _pRow('Grand Total', '$sym${_fmtNum(inv.grandTotal)}', bold: true),
        const Divider(height: 10, thickness: 1, color: Colors.black87),
        Text(
          formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode),
          style: const TextStyle(fontSize: 8, color: Colors.black54),
        ),
        const SizedBox(height: 3),
        _pRow('Paid by', formatPaymentLabel(inv.paymentModes)),
        if (cfg.showUpiQr && upiData.isNotEmpty) ...[
          const SizedBox(height: 6),
          Center(
            child: QrImageView(
              data: upiData,
              size: 46,
              padding: EdgeInsets.zero,
            ),
          ),
        ],
        const SizedBox(height: 8),
        Text(
          cfg.footerNote,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 8.5, color: Colors.black54),
        ),
      ],
    );
  }

  /// Authentic Modern / Classic / Minimal / Fresh / Black & white layout (Screenshots 3 & 5).
  Widget _buildModernOrClean({
    required String sym,
    required String dtStr,
    required String dueStr,
    required Color primary,
    required Color accent,
    required Color tint,
    required bool isBanner,
    required bool isBoldDarkHeader,
    required bool isClassic,
    required bool isMinimal,
    required bool isFresh,
    required bool isDoubleFrame,
    required bool isPillHeader,
    required bool isMonochrome,
    required bool hasLogo,
    required String upiData,
    required String totalQtyStr,
    required List<TaxRateSummary> taxRates,
  }) {
    final s = _fs;
    final headerBg = isBoldDarkHeader
        ? const Color(0xFF111827)
        : (isBanner ? primary : (isPillHeader ? tint : null));
    final headerFg = isBanner ? Colors.white : Colors.black87;
    final headerSub = isBanner ? Colors.white70 : Colors.black54;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Header Card / Strip
        Container(
          padding: EdgeInsets.all((isBanner || isPillHeader ? 16 : 10) * s),
          decoration: BoxDecoration(
            color: headerBg,
            borderRadius: (isBanner || isPillHeader)
                ? BorderRadius.circular(10 * s)
                : null,
            border: (isBanner || isPillHeader)
                ? (isPillHeader ? Border.all(color: accent) : null)
                : Border(
                    bottom: BorderSide(
                      color: isMonochrome ? Colors.black : accent,
                      width: isMonochrome ? 1.8 : 1.5,
                    ),
                    top: isDoubleFrame
                        ? BorderSide(color: primary, width: 2.5)
                        : BorderSide.none,
                  ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (hasLogo)
                Container(
                  width: 40 * s,
                  height: 40 * s,
                  margin: EdgeInsets.only(right: 10 * s),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8 * s),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SafeShopLogo(
                    logoPath: biz.logoPath,
                    fit: BoxFit.cover,
                    fallback: const SizedBox.shrink(),
                  ),
                ),
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      biz.name,
                      style: TextStyle(
                        fontSize: 17.0 * s,
                        fontWeight: FontWeight.w800,
                        color: headerFg,
                      ),
                    ),
                    if (biz.address.isNotEmpty)
                      Text(
                        biz.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 9.8 * s, color: headerSub),
                      ),
                    if (biz.phone.isNotEmpty || biz.email.isNotEmpty)
                      Text(
                        [
                          if (biz.phone.isNotEmpty) 'Ph: ${biz.phone}',
                          if (biz.email.isNotEmpty) biz.email,
                        ].join(' • '),
                        style: TextStyle(fontSize: 9.8 * s, color: headerSub),
                      ),
                    if (cfg.showGstin && biz.gstin.isNotEmpty)
                      Text(
                        'GSTIN: ${biz.gstin}${biz.stateCode.isNotEmpty ? ' (State ${biz.stateCode})' : ''}',
                        style: TextStyle(
                          fontSize: 9.8 * s,
                          fontWeight: FontWeight.w700,
                          color: headerFg,
                        ),
                      ),
                  ],
                ),
              ),
              SizedBox(width: 12 * s),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _headingText(),
                      style: TextStyle(
                        fontSize: 14.5 * s,
                        fontWeight: FontWeight.w800,
                        color: isBanner
                            ? Colors.white
                            : (isMonochrome ? Colors.black : primary),
                      ),
                    ),
                    Text(
                      'Invoice no. ${inv.billNo}',
                      style: TextStyle(
                        fontSize: 10.0 * s,
                        fontWeight: FontWeight.w600,
                        color: headerFg,
                      ),
                    ),
                    Text(
                      'Date $dtStr',
                      style: TextStyle(fontSize: 9.8 * s, color: headerSub),
                    ),
                    if (biz.taxMode == TaxMode.indiaGst)
                      Text(
                        'Reverse charge: ${extraMeta.reverseCharge ? 'Yes' : 'No'}',
                        style: TextStyle(fontSize: 9.2 * s, color: headerSub),
                      ),
                    if (extraMeta.poNumber.isNotEmpty)
                      Text(
                        'PO: ${extraMeta.poNumber}',
                        style: TextStyle(fontSize: 9.2 * s, color: headerSub),
                      ),
                    if (extraMeta.vehicleNo.isNotEmpty)
                      Text(
                        'Vehicle no.: ${extraMeta.vehicleNo}',
                        style: TextStyle(fontSize: 9.2 * s, color: headerSub),
                      ),
                    if (extraMeta.transporterName.isNotEmpty)
                      Text(
                        'Transporter: ${extraMeta.transporterName}',
                        style: TextStyle(fontSize: 9.2 * s, color: headerSub),
                      ),
                    if (dueStr.isNotEmpty)
                      Text(
                        'Due by $dueStr',
                        style: TextStyle(
                          fontSize: 9.8 * s,
                          fontWeight: FontWeight.w700,
                          color: headerFg,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: 14 * s),

        // BILL TO & SHIP TO Row (Fresh wraps in soft tint card)
        Container(
          padding: isFresh ? EdgeInsets.all(10 * s) : EdgeInsets.zero,
          decoration: isFresh
              ? BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(8 * s),
                )
              : null,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BILL TO',
                      style: TextStyle(
                        fontSize: 9.2 * s,
                        fontWeight: FontWeight.w800,
                        color: isMonochrome ? Colors.black54 : primary,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      inv.partyName,
                      style: TextStyle(
                        fontSize: 12.0 * s,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              if (extraMeta.shipToName.isNotEmpty ||
                  extraMeta.shipToAddress.isNotEmpty)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        'SHIP TO',
                        style: TextStyle(
                          fontSize: 9.2 * s,
                          fontWeight: FontWeight.w800,
                          color: isMonochrome ? Colors.black54 : primary,
                        ),
                      ),
                      SizedBox(height: 2 * s),
                      if (extraMeta.shipToName.isNotEmpty)
                        Text(
                          extraMeta.shipToName,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11.5 * s,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (extraMeta.shipToAddress.isNotEmpty)
                        Text(
                          extraMeta.shipToAddress,
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 9.5 * s,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: 14 * s),

        // Table Header (Modern/B&W filled vs Classic subtle grey vs Minimal hairline rules)
        Container(
          decoration: BoxDecoration(
            color: (isClassic || isMinimal || isFresh)
                ? (isClassic ? const Color(0xFFF3F4F8) : Colors.transparent)
                : primary,
            border: (isMinimal || isClassic || isFresh)
                ? Border(
                    top: BorderSide(
                      color: isMinimal ? Colors.black45 : accent,
                      width: 1.0,
                    ),
                    bottom: BorderSide(
                      color: isMinimal ? Colors.black45 : accent,
                      width: 1.0,
                    ),
                  )
                : null,
          ),
          padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 7 * s),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: (isClassic || isMinimal || isFresh)
                  ? Colors.black87
                  : Colors.white,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24 * s,
                  child: Text(
                    '#',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 10.0 * s,
                    ),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    'Item',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 10.0 * s,
                    ),
                  ),
                ),
                if (cfg.showHsn)
                  Expanded(
                    flex: 2,
                    child: Text(
                      'HSN/SAC',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 9.5 * s,
                      ),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Qty',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 10.0 * s,
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Rate',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 10.0 * s,
                    ),
                  ),
                ),
                if (cfg.showTaxBreakup)
                  Expanded(
                    flex: 2,
                    child: Text(
                      'GST',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 10.0 * s,
                      ),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Amount',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 10.0 * s,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (int i = 0; i < inv.items.length; i++)
          Container(
            padding: EdgeInsets.symmetric(horizontal: 8 * s, vertical: 6.5 * s),
            decoration: BoxDecoration(
              color: isFresh && i.isOdd ? tint.withOpacity(0.55) : null,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 24 * s,
                  child: Text('${i + 1}', style: TextStyle(fontSize: 10.0 * s)),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    inv.items[i].name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 10.0 * s),
                  ),
                ),
                if (cfg.showHsn)
                  Expanded(
                    flex: 2,
                    child: Text(
                      inv.items[i].hsnCode.isEmpty ? '-' : inv.items[i].hsnCode,
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 9.5 * s),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 9.8 * s),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(fontSize: 9.8 * s),
                  ),
                ),
                if (cfg.showTaxBreakup)
                  Expanded(
                    flex: 2,
                    child: Text(
                      inv.items[i].taxRate > 0
                          ? '${inv.items[i].taxRate.toStringAsFixed(0)}%'
                          : '-',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 9.5 * s),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '$sym${_fmtNum(inv.items[i].lineTotal)}',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 10.0 * s,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        SizedBox(height: 16 * s),

        // Lower 2-Column Block: Left (Words, Tax Table, Bank + QR, Terms) | Right (Totals + Signature)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 6,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                    style: TextStyle(
                      fontSize: 9.8 * s,
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                  if (cfg.showTaxBreakup && taxRates.isNotEmpty) ...[
                    SizedBox(height: 10 * s),
                    Container(
                      color: primary,
                      padding: EdgeInsets.symmetric(
                        horizontal: 6 * s,
                        vertical: 4 * s,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tax rate',
                              style: TextStyle(
                                fontSize: 9.0 * s,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'Taxable',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 9.0 * s,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              'GST',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 9.0 * s,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    for (final tr in taxRates)
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 6 * s,
                          vertical: 3.5 * s,
                        ),
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: Colors.grey.shade200),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${tr.taxRate.toStringAsFixed(0)}%',
                                style: TextStyle(fontSize: 9.0 * s),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$sym${_fmtNum(tr.taxableValue)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 9.0 * s),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$sym${_fmtNum(tr.totalTax)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 9.0 * s),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (biz.hasBankDetails ||
                      (cfg.showUpiQr && upiData.isNotEmpty)) ...[
                    SizedBox(height: 10 * s),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (biz.hasBankDetails)
                          Expanded(
                            child: Container(
                              padding: EdgeInsets.all(8 * s),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FC),
                                borderRadius: BorderRadius.circular(6 * s),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'BANK DETAILS',
                                    style: TextStyle(
                                      fontSize: 8.8 * s,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  SizedBox(height: 2 * s),
                                  if (biz.bankHolder.isNotEmpty)
                                    Text(
                                      'Name: ${biz.bankHolder}',
                                      style: TextStyle(fontSize: 8.8 * s),
                                    ),
                                  if (biz.bankAccountNo.isNotEmpty)
                                    Text(
                                      'A/c: ${biz.bankAccountNo}',
                                      style: TextStyle(fontSize: 8.8 * s),
                                    ),
                                  if (biz.bankIfsc.isNotEmpty)
                                    Text(
                                      'IFSC: ${biz.bankIfsc}',
                                      style: TextStyle(fontSize: 8.8 * s),
                                    ),
                                  if (biz.bankName.isNotEmpty)
                                    Text(
                                      biz.bankName,
                                      style: TextStyle(fontSize: 8.8 * s),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        if (biz.hasBankDetails &&
                            cfg.showUpiQr &&
                            upiData.isNotEmpty)
                          SizedBox(width: 8 * s),
                        if (cfg.showUpiQr && upiData.isNotEmpty)
                          Container(
                            padding: EdgeInsets.all(6 * s),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(6 * s),
                            ),
                            child: Column(
                              children: [
                                SizedBox(
                                  width: 56 * s,
                                  height: 56 * s,
                                  child: QrImageView(
                                    data: upiData,
                                    size: 56 * s,
                                    padding: EdgeInsets.zero,
                                  ),
                                ),
                                SizedBox(height: 2 * s),
                                Text(
                                  'Scan to pay $sym${_fmtNum(inv.grandTotal)}',
                                  style: TextStyle(fontSize: 8.0 * s),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (extraMeta.terms.isNotEmpty ||
                      extraMeta.notes.isNotEmpty) ...[
                    SizedBox(height: 10 * s),
                    Text(
                      'TERMS & CONDITIONS',
                      style: TextStyle(
                        fontSize: 8.8 * s,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2 * s),
                    Text(
                      extraMeta.terms.isNotEmpty
                          ? extraMeta.terms
                          : extraMeta.notes,
                      style: TextStyle(
                        fontSize: 8.8 * s,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(width: 16 * s),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Items: ${inv.items.length} · Qty: $totalQtyStr',
                    style: TextStyle(fontSize: 9.5 * s, color: Colors.black54),
                  ),
                  SizedBox(height: 2 * s),
                  ..._buildSummaryChargeRows(
                    sym,
                    fontSize: 10.0 * s,
                    boldSize: 12.0 * s,
                  ),
                  const Divider(height: 8, color: Colors.black54),
                  if (isBoldDarkHeader || isFresh)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8 * s,
                        vertical: 6 * s,
                      ),
                      decoration: BoxDecoration(
                        color: isBoldDarkHeader ? primary : tint,
                        borderRadius: BorderRadius.circular(6 * s),
                        border: isFresh
                            ? Border.all(color: primary, width: 0.9)
                            : null,
                      ),
                      child: _pRow(
                        'TOTAL',
                        '$sym${_fmtNum(inv.grandTotal)}',
                        bold: true,
                        color: isBoldDarkHeader ? Colors.white : primary,
                        fontSize: 10.0 * s,
                        boldSize: 12.5 * s,
                      ),
                    )
                  else
                    _pRow(
                      'TOTAL',
                      '$sym${_fmtNum(inv.grandTotal)}',
                      bold: true,
                      color: Colors.black87,
                      fontSize: 10.0 * s,
                      boldSize: 12.5 * s,
                    ),
                  const Divider(height: 8, color: Colors.black54),
                  _pRow(
                    'Paid by',
                    formatPaymentLabel(inv.paymentModes),
                    fontSize: 9.8 * s,
                    boldSize: 11.0 * s,
                  ),
                  if (inv.dueAmount > 0)
                    _pRow(
                      'Balance due',
                      '$sym${_fmtNum(inv.dueAmount)}',
                      bold: true,
                      fontSize: 9.8 * s,
                      boldSize: 11.0 * s,
                    ),
                  if (cfg.showSignature) ...[
                    SizedBox(height: 24 * s),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            'For ${biz.name}',
                            style: TextStyle(
                              fontSize: 10.0 * s,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 18 * s),
                          if (extraMeta.signatureText.isNotEmpty)
                            Text(
                              extraMeta.signatureText,
                              style: TextStyle(
                                fontSize: 11.5 * s,
                                fontStyle: FontStyle.italic,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          Container(
                            width: 110 * s,
                            height: 1,
                            color: Colors.black38,
                          ),
                          SizedBox(height: 3 * s),
                          Text(
                            'Authorised signatory',
                            style: TextStyle(
                              fontSize: 9.2 * s,
                              color: Colors.black54,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        SizedBox(height: 28 * s),
        Text(
          cfg.footerNote,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9.8 * s, color: Colors.black54),
        ),
        const Spacer(),
      ],
    );
  }

  /// Authentic Khazana Grid Layout with full vertical borders & shaded columns (Screenshot 2).
  Widget _buildGridLayout(
    String sym,
    String dtStr,
    String dueStr,
    Color primary,
    Color tint,
    bool hasLogo,
    String upiData,
    String totalQtyStr,
  ) {
    final s = _fs;
    final borderCol = Colors.grey.shade600;
    final gridCols = <({int flex, Color? bg, bool showRight})>[
      (flex: 1, bg: null, showRight: true),
      (flex: 4, bg: null, showRight: true),
      if (cfg.showHsn) (flex: 2, bg: null, showRight: true),
      (flex: 2, bg: null, showRight: true),
      (flex: 2, bg: tint, showRight: true),
      if (cfg.showTaxBreakup) (flex: 2, bg: null, showRight: true),
      (flex: 3, bg: tint, showRight: false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            _headingText(),
            style: TextStyle(
              fontSize: 12.5 * s,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
        ),
        SizedBox(height: 6 * s),
        Expanded(
          child: Container(
            decoration: BoxDecoration(border: Border.all(color: borderCol)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Shop Banner inside Grid box
                Container(
                  padding: EdgeInsets.all(10 * s),
                  decoration: BoxDecoration(
                    border: Border(bottom: BorderSide(color: borderCol)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hasLogo)
                        Container(
                          width: 34 * s,
                          height: 34 * s,
                          margin: EdgeInsets.only(right: 10 * s),
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6 * s),
                          ),
                          child: SafeShopLogo(
                            logoPath: biz.logoPath,
                            fit: BoxFit.cover,
                            fallback: const SizedBox.shrink(),
                          ),
                        ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              biz.name.toUpperCase(),
                              style: TextStyle(
                                fontSize: 14.5 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (biz.address.isNotEmpty)
                              Text(
                                biz.address,
                                style: TextStyle(fontSize: 9.5 * s),
                              ),
                            if (biz.phone.isNotEmpty || biz.email.isNotEmpty)
                              Text(
                                [
                                  if (biz.phone.isNotEmpty) 'Ph: ${biz.phone}',
                                  if (biz.email.isNotEmpty) biz.email,
                                ].join(' • '),
                                style: TextStyle(fontSize: 9.2 * s),
                              ),
                            if (cfg.showGstin && biz.gstin.isNotEmpty)
                              Text(
                                'GSTIN: ${biz.gstin}${biz.stateCode.isNotEmpty ? ' • State: ${biz.stateCode}' : ''}',
                                style: TextStyle(
                                  fontSize: 9.5 * s,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Bill To / Ship To left | Invoice Meta right
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Container(
                          padding: EdgeInsets.all(8 * s),
                          decoration: BoxDecoration(
                            border: Border(
                              right: BorderSide(color: borderCol),
                              bottom: BorderSide(color: borderCol),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bill to',
                                style: TextStyle(
                                  fontSize: 8.8 * s,
                                  color: Colors.black54,
                                ),
                              ),
                              Text(
                                inv.partyName,
                                style: TextStyle(
                                  fontSize: 11.0 * s,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (extraMeta.shipToName.isNotEmpty ||
                                  extraMeta.shipToAddress.isNotEmpty) ...[
                                Divider(height: 10 * s),
                                Text(
                                  'Ship to',
                                  style: TextStyle(
                                    fontSize: 8.8 * s,
                                    color: Colors.black54,
                                  ),
                                ),
                                if (extraMeta.shipToName.isNotEmpty)
                                  Text(
                                    extraMeta.shipToName,
                                    style: TextStyle(
                                      fontSize: 10.2 * s,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                if (extraMeta.shipToAddress.isNotEmpty)
                                  Text(
                                    extraMeta.shipToAddress,
                                    style: TextStyle(
                                      fontSize: 9.0 * s,
                                      color: Colors.black54,
                                    ),
                                  ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: Container(
                          padding: EdgeInsets.all(8 * s),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: borderCol),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _pRow(
                                'Invoice no.',
                                inv.billNo,
                                fontSize: 9.5 * s,
                              ),
                              _pRow('Date', dtStr, fontSize: 9.5 * s),
                              if (extraMeta.poNumber.isNotEmpty)
                                _pRow(
                                  'P.O. number',
                                  extraMeta.poNumber,
                                  fontSize: 9.5 * s,
                                ),
                              if (biz.taxMode == TaxMode.indiaGst)
                                _pRow(
                                  'Reverse charge',
                                  extraMeta.reverseCharge ? 'Yes' : 'No',
                                  fontSize: 9.5 * s,
                                ),
                              if (extraMeta.vehicleNo.isNotEmpty)
                                _pRow(
                                  'Vehicle no.',
                                  extraMeta.vehicleNo,
                                  fontSize: 9.5 * s,
                                ),
                              if (dueStr.isNotEmpty)
                                _pRow('Due by', dueStr, fontSize: 9.5 * s),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Grid Table Header (with shaded Rate / TOTAL cols)
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F8),
                    border: Border(bottom: BorderSide(color: borderCol)),
                  ),
                  child: Row(
                    children: [
                      _gCell('Sl', flex: 1, bold: true, borderCol: borderCol),
                      _gCell(
                        'Description',
                        flex: 4,
                        bold: true,
                        borderCol: borderCol,
                      ),
                      if (cfg.showHsn)
                        _gCell(
                          'HSN',
                          flex: 2,
                          bold: true,
                          borderCol: borderCol,
                        ),
                      _gCell(
                        'Qty',
                        flex: 2,
                        bold: true,
                        align: TextAlign.right,
                        borderCol: borderCol,
                      ),
                      _gCell(
                        'Rate',
                        flex: 2,
                        bold: true,
                        align: TextAlign.right,
                        bg: tint,
                        borderCol: borderCol,
                      ),
                      if (cfg.showTaxBreakup)
                        _gCell(
                          'GST',
                          flex: 2,
                          bold: true,
                          align: TextAlign.right,
                          borderCol: borderCol,
                        ),
                      _gCell(
                        'TOTAL',
                        flex: 3,
                        bold: true,
                        align: TextAlign.right,
                        bg: tint,
                        borderCol: borderCol,
                        showRight: false,
                      ),
                    ],
                  ),
                ),
                for (int i = 0; i < inv.items.length; i++)
                  Container(
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: borderCol.withOpacity(0.45)),
                      ),
                    ),
                    child: Row(
                      children: [
                        _gCell('${i + 1}', flex: 1, borderCol: borderCol),
                        _gCell(
                          inv.items[i].name,
                          flex: 4,
                          borderCol: borderCol,
                        ),
                        if (cfg.showHsn)
                          _gCell(
                            inv.items[i].hsnCode.isEmpty
                                ? '-'
                                : inv.items[i].hsnCode,
                            flex: 2,
                            borderCol: borderCol,
                          ),
                        _gCell(
                          '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                          flex: 2,
                          align: TextAlign.right,
                          borderCol: borderCol,
                        ),
                        _gCell(
                          '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
                          flex: 2,
                          align: TextAlign.right,
                          bg: tint,
                          borderCol: borderCol,
                        ),
                        if (cfg.showTaxBreakup)
                          _gCell(
                            inv.items[i].taxRate > 0
                                ? '${inv.items[i].taxRate.toStringAsFixed(0)}%'
                                : '-',
                            flex: 2,
                            align: TextAlign.right,
                            borderCol: borderCol,
                          ),
                        _gCell(
                          '$sym${_fmtNum(inv.items[i].lineTotal)}',
                          flex: 3,
                          align: TextAlign.right,
                          bold: true,
                          bg: tint,
                          borderCol: borderCol,
                          showRight: false,
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _buildVerticalFillerColumns(gridCols, borderCol),
                ),
                // Summary Strip + Lower Grid
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8 * s,
                    vertical: 6 * s,
                  ),
                  decoration: BoxDecoration(
                    color: tint,
                    border: Border(
                      top: BorderSide(color: borderCol),
                      bottom: BorderSide(color: borderCol),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Items: ${inv.items.length} ($totalQtyStr qty)',
                        style: TextStyle(
                          fontSize: 9.8 * s,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        '$sym${_fmtNum(inv.grandTotal)}',
                        style: TextStyle(
                          fontSize: 11.2 * s,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(8 * s),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 6,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'IN WORDS: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                              style: TextStyle(
                                fontSize: 9.2 * s,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (biz.hasBankDetails) ...[
                              SizedBox(height: 6 * s),
                              Container(
                                padding: EdgeInsets.all(6 * s),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    color: Colors.grey.shade400,
                                  ),
                                  color: const Color(0xFFF9FAFB),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'BANK DETAILS',
                                      style: TextStyle(
                                        fontSize: 8.5 * s,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (biz.bankHolder.isNotEmpty)
                                      Text(
                                        'Name: ${biz.bankHolder}',
                                        style: TextStyle(fontSize: 8.5 * s),
                                      ),
                                    if (biz.bankAccountNo.isNotEmpty)
                                      Text(
                                        'A/c: ${biz.bankAccountNo}',
                                        style: TextStyle(fontSize: 8.5 * s),
                                      ),
                                    if (biz.bankIfsc.isNotEmpty)
                                      Text(
                                        'IFSC: ${biz.bankIfsc}',
                                        style: TextStyle(fontSize: 8.5 * s),
                                      ),
                                    if (biz.bankName.isNotEmpty)
                                      Text(
                                        biz.bankName,
                                        style: TextStyle(fontSize: 8.5 * s),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                            if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                              SizedBox(height: 8 * s),
                              Row(
                                children: [
                                  SizedBox(
                                    width: 52 * s,
                                    height: 52 * s,
                                    child: QrImageView(
                                      data: upiData,
                                      size: 52 * s,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                  SizedBox(width: 6 * s),
                                  Text(
                                    'Scan to pay\n$sym${_fmtNum(inv.grandTotal)}',
                                    style: TextStyle(fontSize: 8.2 * s),
                                  ),
                                ],
                              ),
                            ],
                            if (extraMeta.terms.isNotEmpty ||
                                extraMeta.notes.isNotEmpty) ...[
                              SizedBox(height: 6 * s),
                              Text(
                                'Terms: ${extraMeta.terms.isNotEmpty ? extraMeta.terms : extraMeta.notes}',
                                style: TextStyle(
                                  fontSize: 8.5 * s,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      SizedBox(width: 10 * s),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(
                              padding: EdgeInsets.all(7 * s),
                              decoration: BoxDecoration(
                                border: Border.all(color: borderCol),
                              ),
                              child: Column(
                                children: [
                                  ..._buildSummaryChargeRows(
                                    sym,
                                    fontSize: 9.5 * s,
                                    boldSize: 11.0 * s,
                                  ),
                                  const Divider(
                                    height: 6,
                                    color: Colors.black54,
                                  ),
                                  _pRow(
                                    'Total',
                                    '$sym${_fmtNum(inv.grandTotal)}',
                                    bold: true,
                                    fontSize: 9.8 * s,
                                    boldSize: 11.8 * s,
                                  ),
                                  _pRow(
                                    'Paid by',
                                    formatPaymentLabel(inv.paymentModes),
                                    fontSize: 9.2 * s,
                                    boldSize: 10.5 * s,
                                  ),
                                  if (inv.dueAmount > 0)
                                    _pRow(
                                      'Balance due',
                                      '$sym${_fmtNum(inv.dueAmount)}',
                                      bold: true,
                                      fontSize: 9.2 * s,
                                      boldSize: 10.5 * s,
                                    ),
                                ],
                              ),
                            ),
                            if (cfg.showSignature) ...[
                              SizedBox(height: 16 * s),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Column(
                                  children: [
                                    Text(
                                      'For ${biz.name}',
                                      style: TextStyle(
                                        fontSize: 9.5 * s,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(height: 14 * s),
                                    if (extraMeta.signatureText.isNotEmpty)
                                      Text(
                                        extraMeta.signatureText,
                                        style: TextStyle(
                                          fontSize: 10.5 * s,
                                          fontStyle: FontStyle.italic,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    Container(
                                      width: 100 * s,
                                      height: 1,
                                      color: Colors.black38,
                                    ),
                                    SizedBox(height: 2 * s),
                                    Text(
                                      'Authorised signatory',
                                      style: TextStyle(
                                        fontSize: 8.5 * s,
                                        color: Colors.black54,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: 8 * s),
        Text(
          cfg.footerNote,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 9.0 * s, color: Colors.black54),
        ),
      ],
    );
  }

  /// Authentic Khazana Traditional Boxed GST Invoice + HSN Tax Analysis Table (Screenshot 4).
  Widget _buildTraditionalBoxed(
    String sym,
    String dtStr,
    String dueStr,
    Color primary,
    Color tint,
    bool hasLogo,
    String upiData,
    String totalQtyStr,
    List<HsnTaxSummary> hsnRows,
  ) {
    final s = _fs;
    const borderCol = Color(0xFF1F2937);
    final split = _gstSplit();
    final isIgst = split.igst > 0.004;
    final tradCols = <({int flex, Color? bg, bool showRight})>[
      (flex: 1, bg: null, showRight: true),
      (flex: 4, bg: null, showRight: true),
      if (cfg.showHsn) (flex: 2, bg: null, showRight: true),
      (flex: 2, bg: null, showRight: true),
      (flex: 2, bg: null, showRight: true),
      if (cfg.showTaxBreakup) (flex: 2, bg: null, showRight: true),
      (flex: 3, bg: null, showRight: false),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            _headingText(),
            style: TextStyle(
              fontSize: 13.0 * s,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
        ),
        SizedBox(height: 6 * s),
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: borderCol, width: 1.1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Split Top Box
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Container(
                          padding: EdgeInsets.all(8 * s),
                          decoration: const BoxDecoration(
                            border: Border(
                              right: BorderSide(color: borderCol),
                              bottom: BorderSide(color: borderCol),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (hasLogo)
                                Container(
                                  width: 32 * s,
                                  height: 32 * s,
                                  margin: EdgeInsets.only(right: 8 * s),
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(4 * s),
                                  ),
                                  child: SafeShopLogo(
                                    logoPath: biz.logoPath,
                                    fit: BoxFit.cover,
                                    fallback: const SizedBox.shrink(),
                                  ),
                                ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      biz.name,
                                      style: TextStyle(
                                        fontSize: 13.0 * s,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (biz.address.isNotEmpty)
                                      Text(
                                        biz.address,
                                        style: TextStyle(fontSize: 9.2 * s),
                                      ),
                                    if (biz.phone.isNotEmpty ||
                                        biz.email.isNotEmpty)
                                      Text(
                                        [
                                          if (biz.phone.isNotEmpty)
                                            'Ph: ${biz.phone}',
                                          if (biz.email.isNotEmpty) biz.email,
                                        ].join(' • '),
                                        style: TextStyle(fontSize: 9.0 * s),
                                      ),
                                    if (cfg.showGstin && biz.gstin.isNotEmpty)
                                      Text(
                                        'GSTIN: ${biz.gstin}',
                                        style: TextStyle(
                                          fontSize: 9.2 * s,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    if (biz.stateCode.isNotEmpty)
                                      Text(
                                        'State Code: ${biz.stateCode}',
                                        style: TextStyle(fontSize: 9.0 * s),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 5,
                        child: Container(
                          padding: EdgeInsets.all(8 * s),
                          decoration: const BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: borderCol),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _pRow(
                                'Invoice no.',
                                inv.billNo,
                                fontSize: 9.5 * s,
                              ),
                              _pRow('Date', dtStr, fontSize: 9.5 * s),
                              if (biz.taxMode == TaxMode.indiaGst)
                                _pRow(
                                  'Reverse charge',
                                  extraMeta.reverseCharge ? 'Yes' : 'No',
                                  fontSize: 9.5 * s,
                                ),
                              if (dueStr.isNotEmpty)
                                _pRow('Due by', dueStr, fontSize: 9.5 * s),
                              if (extraMeta.poNumber.isNotEmpty)
                                _pRow(
                                  'P.O. number',
                                  extraMeta.poNumber,
                                  fontSize: 9.5 * s,
                                ),
                              if (extraMeta.vehicleNo.isNotEmpty)
                                _pRow(
                                  'Vehicle no.',
                                  extraMeta.vehicleNo,
                                  fontSize: 9.5 * s,
                                ),
                              if (extraMeta.transporterName.isNotEmpty)
                                _pRow(
                                  'Transporter',
                                  extraMeta.transporterName,
                                  fontSize: 9.5 * s,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // Bill To | Ship To Box
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.all(8 * s),
                          decoration: BoxDecoration(
                            border: Border(
                              right:
                                  extraMeta.shipToName.isNotEmpty ||
                                      extraMeta.shipToAddress.isNotEmpty
                                  ? const BorderSide(color: borderCol)
                                  : BorderSide.none,
                              bottom: const BorderSide(color: borderCol),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Bill to',
                                style: TextStyle(
                                  fontSize: 8.8 * s,
                                  color: Colors.black54,
                                ),
                              ),
                              Text(
                                inv.partyName,
                                style: TextStyle(
                                  fontSize: 10.8 * s,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (extraMeta.shipToName.isNotEmpty ||
                          extraMeta.shipToAddress.isNotEmpty)
                        Expanded(
                          child: Container(
                            padding: EdgeInsets.all(8 * s),
                            decoration: const BoxDecoration(
                              border: Border(
                                bottom: BorderSide(color: borderCol),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ship to',
                                  style: TextStyle(
                                    fontSize: 8.8 * s,
                                    color: Colors.black54,
                                  ),
                                ),
                                if (extraMeta.shipToName.isNotEmpty)
                                  Text(
                                    extraMeta.shipToName,
                                    style: TextStyle(
                                      fontSize: 10.5 * s,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                if (extraMeta.shipToAddress.isNotEmpty)
                                  Text(
                                    extraMeta.shipToAddress,
                                    style: TextStyle(
                                      fontSize: 9.0 * s,
                                      color: Colors.black54,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Items Table Header
                Container(
                  color: const Color(0xFFF3F4F6),
                  child: Row(
                    children: [
                      _gCell('Sl', flex: 1, bold: true, borderCol: borderCol),
                      _gCell(
                        'Description of goods',
                        flex: 4,
                        bold: true,
                        borderCol: borderCol,
                      ),
                      if (cfg.showHsn)
                        _gCell(
                          'HSN/SAC',
                          flex: 2,
                          bold: true,
                          borderCol: borderCol,
                        ),
                      _gCell(
                        'Qty',
                        flex: 2,
                        bold: true,
                        align: TextAlign.right,
                        borderCol: borderCol,
                      ),
                      _gCell(
                        'Rate',
                        flex: 2,
                        bold: true,
                        align: TextAlign.right,
                        borderCol: borderCol,
                      ),
                      if (cfg.showTaxBreakup)
                        _gCell(
                          'GST',
                          flex: 2,
                          bold: true,
                          align: TextAlign.right,
                          borderCol: borderCol,
                        ),
                      _gCell(
                        'Amount',
                        flex: 3,
                        bold: true,
                        align: TextAlign.right,
                        borderCol: borderCol,
                        showRight: false,
                      ),
                    ],
                  ),
                ),
                for (int i = 0; i < inv.items.length; i++)
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: borderCol)),
                    ),
                    child: Row(
                      children: [
                        _gCell('${i + 1}', flex: 1, borderCol: borderCol),
                        _gCell(
                          inv.items[i].name,
                          flex: 4,
                          borderCol: borderCol,
                        ),
                        if (cfg.showHsn)
                          _gCell(
                            inv.items[i].hsnCode.isEmpty
                                ? '-'
                                : inv.items[i].hsnCode,
                            flex: 2,
                            borderCol: borderCol,
                          ),
                        _gCell(
                          '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                          flex: 2,
                          align: TextAlign.right,
                          borderCol: borderCol,
                        ),
                        _gCell(
                          '$sym${inv.items[i].unitPrice.toStringAsFixed(2)}',
                          flex: 2,
                          align: TextAlign.right,
                          borderCol: borderCol,
                        ),
                        if (cfg.showTaxBreakup)
                          _gCell(
                            inv.items[i].taxRate > 0
                                ? '${inv.items[i].taxRate.toStringAsFixed(0)}%'
                                : '-',
                            flex: 2,
                            align: TextAlign.right,
                            borderCol: borderCol,
                          ),
                        _gCell(
                          '$sym${_fmtNum(inv.items[i].lineTotal)}',
                          flex: 3,
                          align: TextAlign.right,
                          bold: true,
                          borderCol: borderCol,
                          showRight: false,
                        ),
                      ],
                    ),
                  ),
                Expanded(
                  child: _buildVerticalFillerColumns(tradCols, borderCol),
                ),
                // Tally Totals inside table footer
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: 8 * s,
                    vertical: 6 * s,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: borderCol)),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(
                          'Items: ${inv.items.length} · Total Qty: $totalQtyStr',
                          style: TextStyle(
                            fontSize: 9.0 * s,
                            color: Colors.black54,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 6,
                        child: Column(
                          children: [
                            ..._buildSummaryChargeRows(
                              sym,
                              fontSize: 9.8 * s,
                              boldSize: 11.0 * s,
                            ),
                            const Divider(height: 8, color: borderCol),
                            _pRow(
                              'TOTAL',
                              '$sym${_fmtNum(inv.grandTotal)}',
                              bold: true,
                              color: primary,
                              fontSize: 10.0 * s,
                              boldSize: 12.2 * s,
                            ),
                            _pRow(
                              'Paid by',
                              formatPaymentLabel(inv.paymentModes),
                              fontSize: 9.0 * s,
                              boldSize: 10.0 * s,
                            ),
                            if (inv.dueAmount > 0)
                              _pRow(
                                'Balance due',
                                '$sym${_fmtNum(inv.dueAmount)}',
                                bold: true,
                                fontSize: 9.0 * s,
                                boldSize: 10.0 * s,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // HSN Tax Summary Table (if GST rows exist)
                if (cfg.showTaxBreakup && hsnRows.isNotEmpty) ...[
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: 8 * s,
                      vertical: 4 * s,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFFF3F4F6),
                      border: Border(
                        top: BorderSide(color: borderCol),
                        bottom: BorderSide(color: borderCol),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            'HSN/SAC',
                            style: TextStyle(
                              fontSize: 8.8 * s,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Taxable val',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 8.8 * s,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (isIgst)
                          Expanded(
                            flex: 2,
                            child: Text(
                              'IGST',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 8.8 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          )
                        else ...[
                          Expanded(
                            flex: 2,
                            child: Text(
                              'CGST',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 8.8 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              'SGST',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 8.8 * s,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                        Expanded(
                          flex: 2,
                          child: Text(
                            'Total tax',
                            textAlign: TextAlign.right,
                            style: TextStyle(
                              fontSize: 8.8 * s,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final hr in hsnRows)
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 8 * s,
                        vertical: 3.5 * s,
                      ),
                      decoration: const BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.black26),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              hr.hsnCode,
                              style: TextStyle(fontSize: 8.8 * s),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '$sym${_fmtNum(hr.taxableValue)}',
                              textAlign: TextAlign.right,
                              style: TextStyle(fontSize: 8.8 * s),
                            ),
                          ),
                          if (isIgst)
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$sym${_fmtNum(hr.totalTax)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 8.8 * s),
                              ),
                            )
                          else ...[
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$sym${_fmtNum(hr.cgst)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 8.8 * s),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                '$sym${_fmtNum(hr.sgst)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(fontSize: 8.8 * s),
                              ),
                            ),
                          ],
                          Expanded(
                            flex: 2,
                            child: Text(
                              '$sym${_fmtNum(hr.totalTax)}',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 8.8 * s,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                // Bank Details + Words + QR + Signatory footer inside outer box
                Container(
                  padding: EdgeInsets.all(8 * s),
                  decoration: const BoxDecoration(
                    border: Border(top: BorderSide(color: borderCol)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                              style: TextStyle(
                                fontSize: 9.0 * s,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (biz.hasBankDetails) ...[
                              SizedBox(height: 5 * s),
                              Text(
                                'Bank: ${[if (biz.bankName.isNotEmpty) biz.bankName, if (biz.bankAccountNo.isNotEmpty) 'A/c ${biz.bankAccountNo}', if (biz.bankIfsc.isNotEmpty) 'IFSC ${biz.bankIfsc}'].join(' • ')}',
                                style: TextStyle(
                                  fontSize: 8.6 * s,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                            if (extraMeta.terms.isNotEmpty ||
                                extraMeta.notes.isNotEmpty) ...[
                              SizedBox(height: 4 * s),
                              Text(
                                'Declaration: ${extraMeta.terms.isNotEmpty ? extraMeta.terms : extraMeta.notes}',
                                style: TextStyle(
                                  fontSize: 8.4 * s,
                                  color: Colors.black54,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                        SizedBox(width: 8 * s),
                        SizedBox(
                          width: 52 * s,
                          height: 52 * s,
                          child: QrImageView(
                            data: upiData,
                            size: 52 * s,
                            padding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                      if (cfg.showSignature) ...[
                        SizedBox(width: 12 * s),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'For ${biz.name}',
                              style: TextStyle(
                                fontSize: 9.2 * s,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            SizedBox(height: 16 * s),
                            if (extraMeta.signatureText.isNotEmpty)
                              Text(
                                extraMeta.signatureText,
                                style: TextStyle(
                                  fontSize: 10.0 * s,
                                  fontStyle: FontStyle.italic,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            Text(
                              'Authorised signatory',
                              style: TextStyle(
                                fontSize: 8.6 * s,
                                color: Colors.black54,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _gCell(
    String text, {
    required int flex,
    required Color borderCol,
    bool bold = false,
    TextAlign align = TextAlign.left,
    Color? bg,
    bool showRight = true,
    double? fontSize,
  }) {
    final fSize = fontSize ?? 9.5 * _fs;
    return Expanded(
      flex: flex,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 6 * _fs, vertical: 5 * _fs),
        decoration: BoxDecoration(
          color: bg,
          border: showRight
              ? Border(right: BorderSide(color: borderCol))
              : null,
        ),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: TextStyle(
            fontSize: fSize,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _pRow(
    String l,
    String r, {
    bool bold = false,
    Color? color,
    double fontSize = 9.5,
    double boldSize = 11.0,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: bold ? boldSize : fontSize,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            r,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: bold ? boldSize : fontSize,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
