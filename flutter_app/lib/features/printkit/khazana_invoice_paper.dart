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
                      LiveInvoicePaperPreview(
                        biz: biz,
                        inv: inv,
                        cfg: draft,
                        extraMeta: extraMeta,
                      ),
                      const SizedBox(height: 16),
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

  @override
  Widget build(BuildContext context) {
    final sym = biz.currencySymbol;
    final look = cfg.look;
    final primary = cfg.effectivePrimary;
    final accent = cfg.effectiveAccent;
    final tint = cfg.effectiveTint;
    final isThermal = cfg.isThermalPaper;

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

    final paperWidget = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(isThermal ? 8 : 12),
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
        padding: EdgeInsets.all(isThermal ? 12 : 14),
        child: DefaultTextStyle(
          style: TextStyle(
            color: Colors.black87,
            fontSize: 9.5,
            fontFamily: isThermal ? 'monospace' : 'Inter',
          ),
          child: isThermal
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
                            ))),
        ),
      ),
    );
    if (isThermal) {
      return Center(
        child: SizedBox(
          width: cfg.paperSize == '58mm' ? 215.0 : 260.0,
          child: paperWidget,
        ),
      );
    }
    return paperWidget;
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
                children: [
                  _pRow(
                    inv.taxTotal > 0 ? 'Taxable value' : 'Subtotal',
                    _fmtNum(inv.subtotal),
                  ),
                  if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                    _pRow('CGST', _fmtNum(inv.taxTotal / 2)),
                    _pRow('SGST', _fmtNum(inv.taxTotal / 2)),
                  ],
                ],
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
          padding: EdgeInsets.all(isBanner || isPillHeader ? 12 : 6),
          decoration: BoxDecoration(
            color: headerBg,
            borderRadius: (isBanner || isPillHeader)
                ? BorderRadius.circular(8)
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
                  width: 30,
                  height: 30,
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
              Expanded(
                flex: 6,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      biz.name,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: headerFg,
                      ),
                    ),
                    if (biz.address.isNotEmpty)
                      Text(
                        biz.address,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 7.5, color: headerSub),
                      ),
                    if (biz.phone.isNotEmpty || biz.email.isNotEmpty)
                      Text(
                        [
                          if (biz.phone.isNotEmpty) 'Ph: ${biz.phone}',
                          if (biz.email.isNotEmpty) biz.email,
                        ].join(' • '),
                        style: TextStyle(fontSize: 7.5, color: headerSub),
                      ),
                    if (cfg.showGstin && biz.gstin.isNotEmpty)
                      Text(
                        'GSTIN: ${biz.gstin}',
                        style: TextStyle(
                          fontSize: 7.5,
                          fontWeight: FontWeight.w700,
                          color: headerFg,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 5,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _headingText(),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: isBanner
                            ? Colors.white
                            : (isMonochrome ? Colors.black : primary),
                      ),
                    ),
                    Text(
                      'Invoice no. ${inv.billNo}',
                      style: TextStyle(fontSize: 7.5, color: headerFg),
                    ),
                    Text(
                      'Date $dtStr',
                      style: TextStyle(fontSize: 7.5, color: headerSub),
                    ),
                    if (biz.taxMode == TaxMode.indiaGst)
                      Text(
                        'Reverse charge: ${extraMeta.reverseCharge ? 'Yes' : 'No'}',
                        style: TextStyle(fontSize: 7, color: headerSub),
                      ),
                    if (extraMeta.poNumber.isNotEmpty)
                      Text(
                        'PO: ${extraMeta.poNumber}',
                        style: TextStyle(fontSize: 7, color: headerSub),
                      ),
                    if (extraMeta.vehicleNo.isNotEmpty)
                      Text(
                        'Vehicle no.: ${extraMeta.vehicleNo}',
                        style: TextStyle(fontSize: 7, color: headerSub),
                      ),
                    if (dueStr.isNotEmpty)
                      Text(
                        'Due by $dueStr',
                        style: TextStyle(
                          fontSize: 7.5,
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
        const SizedBox(height: 8),

        // BILL TO & SHIP TO Row (Fresh wraps in soft tint card)
        Container(
          padding: isFresh ? const EdgeInsets.all(8) : EdgeInsets.zero,
          decoration: isFresh
              ? BoxDecoration(
                  color: tint,
                  borderRadius: BorderRadius.circular(6),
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
                        fontSize: 7.2,
                        fontWeight: FontWeight.w800,
                        color: isMonochrome ? Colors.black54 : primary,
                      ),
                    ),
                    Text(
                      inv.partyName,
                      style: const TextStyle(
                        fontSize: 9,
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
                          fontSize: 7.2,
                          fontWeight: FontWeight.w800,
                          color: isMonochrome ? Colors.black54 : primary,
                        ),
                      ),
                      if (extraMeta.shipToName.isNotEmpty)
                        Text(
                          extraMeta.shipToName,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      if (extraMeta.shipToAddress.isNotEmpty)
                        Text(
                          extraMeta.shipToAddress,
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 7.2,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),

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
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 4.5),
          child: DefaultTextStyle.merge(
            style: TextStyle(
              color: (isClassic || isMinimal || isFresh)
                  ? Colors.black87
                  : Colors.white,
            ),
            child: Row(
              children: [
                const SizedBox(
                  width: 14,
                  child: Text(
                    '#',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 7.8,
                    ),
                  ),
                ),
                const Expanded(
                  flex: 4,
                  child: Text(
                    'Item',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 7.8,
                    ),
                  ),
                ),
                if (cfg.showHsn)
                  const Expanded(
                    flex: 2,
                    child: Text(
                      'HSN/SAC',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 7.5,
                      ),
                    ),
                  ),
                const Expanded(
                  flex: 2,
                  child: Text(
                    'Qty',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 7.8,
                    ),
                  ),
                ),
                const Expanded(
                  flex: 2,
                  child: Text(
                    'Rate',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 7.8,
                    ),
                  ),
                ),
                if (cfg.showTaxBreakup)
                  const Expanded(
                    flex: 2,
                    child: Text(
                      'GST',
                      textAlign: TextAlign.right,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 7.8,
                      ),
                    ),
                  ),
                const Expanded(
                  flex: 2,
                  child: Text(
                    'Amount',
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 7.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        for (int i = 0; i < inv.items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3.5),
            decoration: BoxDecoration(
              color: isFresh && i.isOdd ? tint.withOpacity(0.55) : null,
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(fontSize: 7.8),
                  ),
                ),
                Expanded(
                  flex: 4,
                  child: Text(
                    inv.items[i].name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 7.8),
                  ),
                ),
                if (cfg.showHsn)
                  Expanded(
                    flex: 2,
                    child: Text(
                      inv.items[i].hsnCode.isEmpty ? '-' : inv.items[i].hsnCode,
                      textAlign: TextAlign.right,
                      style: const TextStyle(fontSize: 7.5),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '${inv.items[i].qty.toStringAsFixed(0)} ${inv.items[i].unit}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 7.5),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '$sym${inv.items[i].unitPrice.toStringAsFixed(0)}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 7.5),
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
                      style: const TextStyle(fontSize: 7.5),
                    ),
                  ),
                Expanded(
                  flex: 2,
                  child: Text(
                    '$sym${_fmtNum(inv.items[i].lineTotal)}',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 7.8,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),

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
                    style: const TextStyle(
                      fontSize: 7.5,
                      fontStyle: FontStyle.italic,
                      color: Colors.black54,
                    ),
                  ),
                  if (cfg.showTaxBreakup && taxRates.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      color: primary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2.5,
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Tax rate',
                              style: TextStyle(
                                fontSize: 6.8,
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
                                fontSize: 6.8,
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
                                fontSize: 6.8,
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
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 2,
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
                                style: const TextStyle(fontSize: 6.8),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$sym${_fmtNum(tr.taxableValue)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 6.8),
                              ),
                            ),
                            Expanded(
                              child: Text(
                                '$sym${_fmtNum(tr.totalTax)}',
                                textAlign: TextAlign.right,
                                style: const TextStyle(fontSize: 6.8),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (biz.hasBankDetails ||
                      (cfg.showUpiQr && upiData.isNotEmpty)) ...[
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (biz.hasBankDetails)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.all(5),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8F9FC),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'BANK DETAILS',
                                    style: TextStyle(
                                      fontSize: 6.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  if (biz.bankHolder.isNotEmpty)
                                    Text(
                                      'Name: ${biz.bankHolder}',
                                      style: const TextStyle(fontSize: 6.5),
                                    ),
                                  if (biz.bankAccountNo.isNotEmpty)
                                    Text(
                                      'A/c: ${biz.bankAccountNo}',
                                      style: const TextStyle(fontSize: 6.5),
                                    ),
                                  if (biz.bankIfsc.isNotEmpty)
                                    Text(
                                      'IFSC: ${biz.bankIfsc}',
                                      style: const TextStyle(fontSize: 6.5),
                                    ),
                                  if (biz.bankName.isNotEmpty)
                                    Text(
                                      biz.bankName,
                                      style: const TextStyle(fontSize: 6.5),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        if (biz.hasBankDetails &&
                            cfg.showUpiQr &&
                            upiData.isNotEmpty)
                          const SizedBox(width: 6),
                        if (cfg.showUpiQr && upiData.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              border: Border.all(color: Colors.grey.shade300),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Column(
                              children: [
                                QrImageView(
                                  data: upiData,
                                  size: 38,
                                  padding: EdgeInsets.zero,
                                ),
                                Text(
                                  'Scan to pay $sym${_fmtNum(inv.grandTotal)}',
                                  style: const TextStyle(fontSize: 6),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                  if (extraMeta.terms.isNotEmpty ||
                      extraMeta.notes.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    const Text(
                      'TERMS & CONDITIONS',
                      style: TextStyle(
                        fontSize: 6.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      extraMeta.terms.isNotEmpty
                          ? extraMeta.terms
                          : extraMeta.notes,
                      style: const TextStyle(
                        fontSize: 6.5,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Items: ${inv.items.length} · Qty: $totalQtyStr',
                    style: const TextStyle(fontSize: 7, color: Colors.black54),
                  ),
                  _pRow('Subtotal', '$sym${_fmtNum(inv.subtotal)}'),
                  if (inv.discountTotal > 0)
                    _pRow('Discount', '-$sym${_fmtNum(inv.discountTotal)}'),
                  if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                    _pRow('CGST', '$sym${_fmtNum(inv.taxTotal / 2)}'),
                    _pRow('SGST', '$sym${_fmtNum(inv.taxTotal / 2)}'),
                  ],
                  const Divider(height: 6, color: Colors.black54),
                  if (isBoldDarkHeader || isFresh)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isBoldDarkHeader ? primary : tint,
                        borderRadius: BorderRadius.circular(5),
                        border: isFresh
                            ? Border.all(color: primary, width: 0.9)
                            : null,
                      ),
                      child: _pRow(
                        'TOTAL',
                        '$sym${_fmtNum(inv.grandTotal)}',
                        bold: true,
                        color: isBoldDarkHeader ? Colors.white : primary,
                      ),
                    )
                  else
                    _pRow(
                      'TOTAL',
                      '$sym${_fmtNum(inv.grandTotal)}',
                      bold: true,
                      color: Colors.black87,
                    ),
                  const Divider(height: 6, color: Colors.black54),
                  _pRow('Paid by', formatPaymentLabel(inv.paymentModes)),
                  if (inv.dueAmount > 0)
                    _pRow(
                      'Balance due',
                      '$sym${_fmtNum(inv.dueAmount)}',
                      bold: true,
                    ),
                  if (cfg.showSignature) ...[
                    const SizedBox(height: 16),
                    Column(
                      children: [
                        Text(
                          'For ${biz.name}',
                          style: const TextStyle(
                            fontSize: 7.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        if (extraMeta.signatureText.isNotEmpty)
                          Text(
                            extraMeta.signatureText,
                            style: const TextStyle(
                              fontSize: 8.5,
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        Container(width: 78, height: 1, color: Colors.black38),
                        const SizedBox(height: 2),
                        const Text(
                          'Authorised signatory',
                          style: TextStyle(fontSize: 7, color: Colors.black54),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Text(
          cfg.footerNote,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 7.5, color: Colors.black54),
        ),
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
    final borderCol = Colors.grey.shade500;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            'Tax Invoice',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: Colors.black87,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(border: Border.all(color: borderCol)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Shop Banner inside Grid box
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  border: Border(bottom: BorderSide(color: borderCol)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      biz.name.toUpperCase(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (biz.address.isNotEmpty)
                      Text(biz.address, style: const TextStyle(fontSize: 7.2)),
                    if (cfg.showGstin && biz.gstin.isNotEmpty)
                      Text(
                        'GSTIN: ${biz.gstin}',
                        style: const TextStyle(
                          fontSize: 7.2,
                          fontWeight: FontWeight.w700,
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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border(
                            right: BorderSide(color: borderCol),
                            bottom: BorderSide(color: borderCol),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Bill to',
                              style: TextStyle(
                                fontSize: 7,
                                color: Colors.black54,
                              ),
                            ),
                            Text(
                              inv.partyName,
                              style: const TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (extraMeta.shipToName.isNotEmpty) ...[
                              const Divider(height: 8),
                              const Text(
                                'Ship to',
                                style: TextStyle(
                                  fontSize: 7,
                                  color: Colors.black54,
                                ),
                              ),
                              Text(
                                extraMeta.shipToName,
                                style: const TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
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
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          border: Border(bottom: BorderSide(color: borderCol)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _pRow('Invoice no.', inv.billNo),
                            _pRow('Date', dtStr),
                            if (extraMeta.poNumber.isNotEmpty)
                              _pRow('P.O. number', extraMeta.poNumber),
                            _pRow(
                              'Reverse charge',
                              extraMeta.reverseCharge ? 'Yes' : 'No',
                            ),
                            if (dueStr.isNotEmpty) _pRow('Due by', dueStr),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Grid Table Header (with shaded Taxable/TOTAL cols)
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
                      _gCell('HSN', flex: 2, bold: true, borderCol: borderCol),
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
                    border: Border(bottom: BorderSide(color: borderCol)),
                  ),
                  child: Row(
                    children: [
                      _gCell('${i + 1}', flex: 1, borderCol: borderCol),
                      _gCell(inv.items[i].name, flex: 4, borderCol: borderCol),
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
                        '$sym${inv.items[i].unitPrice.toStringAsFixed(0)}',
                        flex: 2,
                        align: TextAlign.right,
                        bg: tint,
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
              // Summary Row + Lower Grid
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: BoxDecoration(
                  color: tint,
                  border: Border(bottom: BorderSide(color: borderCol)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Subtotal ($totalQtyStr qty)',
                      style: const TextStyle(
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$sym${_fmtNum(inv.grandTotal)}',
                      style: const TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 6,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (biz.hasBankDetails)
                            Text(
                              'Bank: ${biz.bankName} • ${biz.bankAccountNo}',
                              style: const TextStyle(fontSize: 7),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            'IN WORDS: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                            style: const TextStyle(fontSize: 7),
                          ),
                          if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            QrImageView(
                              data: upiData,
                              size: 38,
                              padding: EdgeInsets.zero,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 5,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: BoxDecoration(
                          border: Border.all(color: borderCol),
                        ),
                        child: Column(
                          children: [
                            _pRow('Subtotal', '$sym${_fmtNum(inv.subtotal)}'),
                            if (cfg.showTaxBreakup && inv.taxTotal > 0)
                              _pRow('GST', '$sym${_fmtNum(inv.taxTotal)}'),
                            _pRow(
                              'Total',
                              '$sym${_fmtNum(inv.grandTotal)}',
                              bold: true,
                            ),
                            _pRow(
                              'Paid by',
                              formatPaymentLabel(inv.paymentModes),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          cfg.footerNote,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 7.5, color: Colors.black54),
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
    const borderCol = Color(0xFF1F2937);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Text(
            'TAX INVOICE',
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w800,
              color: primary,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: borderCol, width: 1.0),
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
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          border: Border(
                            right: BorderSide(color: borderCol),
                            bottom: BorderSide(color: borderCol),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              biz.name,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (biz.address.isNotEmpty)
                              Text(
                                biz.address,
                                style: const TextStyle(fontSize: 6.8),
                              ),
                            if (cfg.showGstin && biz.gstin.isNotEmpty)
                              Text(
                                'GSTIN: ${biz.gstin}',
                                style: const TextStyle(
                                  fontSize: 6.8,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            if (biz.stateCode.isNotEmpty)
                              Text(
                                'State Code: ${biz.stateCode}',
                                style: const TextStyle(fontSize: 6.8),
                              ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 5,
                      child: Container(
                        padding: const EdgeInsets.all(5),
                        decoration: const BoxDecoration(
                          border: Border(bottom: BorderSide(color: borderCol)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _pRow('Invoice no.', inv.billNo),
                            _pRow('Date', dtStr),
                            _pRow(
                              'Reverse charge',
                              extraMeta.reverseCharge ? 'Yes' : 'No',
                            ),
                            if (dueStr.isNotEmpty) _pRow('Due by', dueStr),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Bill To | Ship To Box
              Container(
                padding: const EdgeInsets.all(5),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: borderCol)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bill to',
                            style: TextStyle(
                              fontSize: 6.5,
                              color: Colors.black54,
                            ),
                          ),
                          Text(
                            inv.partyName,
                            style: const TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (extraMeta.shipToName.isNotEmpty)
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Ship to',
                              style: TextStyle(
                                fontSize: 6.5,
                                color: Colors.black54,
                              ),
                            ),
                            Text(
                              extraMeta.shipToName,
                              style: const TextStyle(
                                fontSize: 8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              // Items + Inside Totals Table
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
                      _gCell(inv.items[i].name, flex: 4, borderCol: borderCol),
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
                        '$sym${inv.items[i].unitPrice.toStringAsFixed(0)}',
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
              // Tally Totals inside table footer
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: borderCol)),
                ),
                child: Column(
                  children: [
                    _pRow('Subtotal', '$sym${_fmtNum(inv.subtotal)}'),
                    if (cfg.showTaxBreakup && inv.taxTotal > 0) ...[
                      _pRow('CGST', '$sym${_fmtNum(inv.taxTotal / 2)}'),
                      _pRow('SGST', '$sym${_fmtNum(inv.taxTotal / 2)}'),
                    ],
                    const Divider(height: 6, color: borderCol),
                    _pRow(
                      'TOTAL',
                      '$sym${_fmtNum(inv.grandTotal)}',
                      bold: true,
                    ),
                  ],
                ),
              ),
              // HSN Tax Summary Table (if GST rows exist)
              if (cfg.showTaxBreakup && hsnRows.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 5,
                    vertical: 3,
                  ),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF3F4F6),
                    border: Border(
                      top: BorderSide(color: borderCol),
                      bottom: BorderSide(color: borderCol),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'HSN/SAC',
                          style: TextStyle(
                            fontSize: 6.8,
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
                            fontSize: 6.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'CGST',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 6.8,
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
                            fontSize: 6.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Total tax',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 6.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                for (final hr in hsnRows)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: const BoxDecoration(
                      border: Border(bottom: BorderSide(color: Colors.black26)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            hr.hsnCode,
                            style: const TextStyle(fontSize: 6.8),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '$sym${_fmtNum(hr.taxableValue)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 6.8),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '$sym${_fmtNum(hr.cgst)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 6.8),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '$sym${_fmtNum(hr.sgst)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(fontSize: 6.8),
                          ),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text(
                            '$sym${_fmtNum(hr.totalTax)}',
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 6.8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
              // Bank Details + QR + Signatory footer inside outer box
              Padding(
                padding: const EdgeInsets.all(6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Text(
                        'In words: ${formatAmountInWords(inv.grandTotal, currencyCode: biz.currencyCode)}',
                        style: const TextStyle(fontSize: 6.8),
                      ),
                    ),
                    if (cfg.showUpiQr && upiData.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      QrImageView(
                        data: upiData,
                        size: 36,
                        padding: EdgeInsets.zero,
                      ),
                    ],
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          'For ${biz.name}',
                          style: const TextStyle(
                            fontSize: 7,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Authorised signatory',
                          style: TextStyle(
                            fontSize: 6.5,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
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
  }) {
    return Expanded(
      flex: flex,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3.5),
        decoration: BoxDecoration(
          color: bg,
          border: showRight
              ? Border(right: BorderSide(color: borderCol))
              : null,
        ),
        child: Text(
          text,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: align,
          style: TextStyle(
            fontSize: 7.2,
            fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _pRow(String l, String r, {bool bold = false, Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 7.5,
                fontWeight: bold ? FontWeight.w800 : FontWeight.w400,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            r,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: bold ? 8.5 : 7.5,
              fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
