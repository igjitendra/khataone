import 'dart:convert';

import 'package:flutter/material.dart';

import '../models/models.dart';

/// 7 Invoice & Receipt Paper Layouts inspired by Khazana (`gd`, `lg`, `fr`, `bn`, `ph`, `rt`, `tl`).
enum InvoiceLayoutStyle {
  a4Modern('a4_modern', 'Modern Accent (A4)', 'Accent header + cards', false),
  a4Classic(
    'a4_classic',
    'Classic Boxed (A4)',
    'Tally-style grid & tax table',
    false,
  ),
  a4Framed(
    'a4_framed',
    'Framed Cards (A4)',
    '4-card info strip + clean rows',
    false,
  ),
  a4Banner('a4_banner', 'Bold Banner (A4)', 'Solid dark/brand top band', false),
  a4Compact(
    'a4_compact',
    'Compact Header (A4)',
    'Two-column GST & party strip',
    false,
  ),
  thermal80mm(
    'thermal_80mm',
    '80mm Thermal Roll',
    '48-col POS receipt roll',
    true,
  ),
  thermal58mm(
    'thermal_58mm',
    '58mm Pocket Roll',
    'Compact 32-col thermal roll',
    true,
  );

  final String id;
  final String label;
  final String subtitle;
  final bool isThermal;

  const InvoiceLayoutStyle(this.id, this.label, this.subtitle, this.isThermal);

  static InvoiceLayoutStyle fromId(String? id) {
    return InvoiceLayoutStyle.values.firstWhere(
      (e) => e.id == id,
      orElse: () => InvoiceLayoutStyle.a4Modern,
    );
  }
}

enum InvoiceLookMotif {
  clean,
  classicHeader,
  grid,
  fresh,
  bannerSplit,
  photoList,
  boldAccent,
  compactTwoCol,
  traditionalBoxed,
  shopBill,
  wholesaleDashed,
  monochrome,
  accentBar,
  doubleFrame,
  solidBanner,
  dots,
  checker,
  botanical,
  kraft,
  pillHeader,
}

class InvoiceLookTheme {
  final String id;
  final String name;
  final String category; // Classic | Modern | Boutique
  final Color primary;
  final Color accent;
  final Color tint;
  final InvoiceLookMotif motif;

  const InvoiceLookTheme({
    required this.id,
    required this.name,
    required this.category,
    required this.primary,
    required this.accent,
    required this.tint,
    required this.motif,
  });

  bool get isMonochrome => motif == InvoiceLookMotif.monochrome;
}

/// Curated Khazana invoice visual themes (14 exact core templates + 27 styled boutique/color themes = 41 total, all unlocked).
const List<InvoiceLookTheme> invoiceLookThemes = [
  InvoiceLookTheme(
    id: 'modern',
    name: 'Modern',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.solidBanner,
  ),
  InvoiceLookTheme(
    id: 'classic',
    name: 'Classic',
    category: 'Classic',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.classicHeader,
  ),
  InvoiceLookTheme(
    id: 'minimal',
    name: 'Minimal',
    category: 'Classic',
    primary: Color(0xFF1F2937),
    accent: Color(0xFF4953CF),
    tint: Color(0xFFF8FAFC),
    motif: InvoiceLookMotif.clean,
  ),
  InvoiceLookTheme(
    id: 'grid',
    name: 'Grid',
    category: 'Classic',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.grid,
  ),
  InvoiceLookTheme(
    id: 'fresh',
    name: 'Fresh',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.fresh,
  ),
  InvoiceLookTheme(
    id: 'banner',
    name: 'Banner',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF1E293B),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.bannerSplit,
  ),
  InvoiceLookTheme(
    id: 'photo',
    name: 'Photo',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFFD97706),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.photoList,
  ),
  InvoiceLookTheme(
    id: 'bold',
    name: 'Bold',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF111827),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.boldAccent,
  ),
  InvoiceLookTheme(
    id: 'elegant',
    name: 'Elegant',
    category: 'Classic',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFF7F8FC),
    motif: InvoiceLookMotif.doubleFrame,
  ),
  InvoiceLookTheme(
    id: 'compact',
    name: 'Compact',
    category: 'Classic',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.compactTwoCol,
  ),
  InvoiceLookTheme(
    id: 'traditional',
    name: 'Traditional',
    category: 'Classic',
    primary: Color(0xFF111827),
    accent: Color(0xFF374151),
    tint: Color(0xFFF8FAFC),
    motif: InvoiceLookMotif.traditionalBoxed,
  ),
  InvoiceLookTheme(
    id: 'shop_bill',
    name: 'Shop bill',
    category: 'Modern',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.shopBill,
  ),
  InvoiceLookTheme(
    id: 'wholesale',
    name: 'Wholesale',
    category: 'Classic',
    primary: Color(0xFF4953CF),
    accent: Color(0xFF6E79F5),
    tint: Color(0xFFEEF0FE),
    motif: InvoiceLookMotif.wholesaleDashed,
  ),
  InvoiceLookTheme(
    id: 'black_white',
    name: 'Black & white',
    category: 'Classic',
    primary: Color(0xFF111827),
    accent: Color(0xFF374151),
    tint: Color(0xFFF3F4F6),
    motif: InvoiceLookMotif.monochrome,
  ),
  InvoiceLookTheme(
    id: 'freelance',
    name: 'Freelance',
    category: 'Modern',
    primary: Color(0xFF2563EB),
    accent: Color(0xFF60A5FA),
    tint: Color(0xFFEFF6FF),
    motif: InvoiceLookMotif.accentBar,
  ),
  InvoiceLookTheme(
    id: 'navy',
    name: 'Navy',
    category: 'Classic',
    primary: Color(0xFF1D254C),
    accent: Color(0xFF3A4998),
    tint: Color(0xFFEBEEF9),
    motif: InvoiceLookMotif.solidBanner,
  ),
  InvoiceLookTheme(
    id: 'corporate',
    name: 'Corporate',
    category: 'Classic',
    primary: Color(0xFF0F3D5E),
    accent: Color(0xFF1E6B9E),
    tint: Color(0xFFEAF3F9),
    motif: InvoiceLookMotif.doubleFrame,
  ),
  InvoiceLookTheme(
    id: 'studio',
    name: 'Studio',
    category: 'Modern',
    primary: Color(0xFF2B2D42),
    accent: Color(0xFF6C63FF),
    tint: Color(0xFFF1EFFF),
    motif: InvoiceLookMotif.accentBar,
  ),
  InvoiceLookTheme(
    id: 'duotone',
    name: 'Duotone',
    category: 'Modern',
    primary: Color(0xFF0D7C66),
    accent: Color(0xFF1ABC9C),
    tint: Color(0xFFE6F8F4),
    motif: InvoiceLookMotif.pillHeader,
  ),
  InvoiceLookTheme(
    id: 'kraft',
    name: 'Kraft',
    category: 'Boutique',
    primary: Color(0xFF5C4033),
    accent: Color(0xFFA47148),
    tint: Color(0xFFF6EFE6),
    motif: InvoiceLookMotif.kraft,
  ),
  InvoiceLookTheme(
    id: 'botanical',
    name: 'Botanical',
    category: 'Boutique',
    primary: Color(0xFF235347),
    accent: Color(0xFF4E8D7C),
    tint: Color(0xFFECF5F0),
    motif: InvoiceLookMotif.botanical,
  ),
  InvoiceLookTheme(
    id: 'lavender',
    name: 'Lavender',
    category: 'Boutique',
    primary: Color(0xFF5B4B8A),
    accent: Color(0xFF8B7AC7),
    tint: Color(0xFFF3F0FC),
    motif: InvoiceLookMotif.pillHeader,
  ),
  InvoiceLookTheme(
    id: 'meadow',
    name: 'Meadow',
    category: 'Boutique',
    primary: Color(0xFF2E6F40),
    accent: Color(0xFF68B684),
    tint: Color(0xFFEEF9F1),
    motif: InvoiceLookMotif.botanical,
  ),
  InvoiceLookTheme(
    id: 'blush',
    name: 'Blush',
    category: 'Boutique',
    primary: Color(0xFF9D4463),
    accent: Color(0xFFE07A9A),
    tint: Color(0xFFFDF0F4),
    motif: InvoiceLookMotif.pillHeader,
  ),
  InvoiceLookTheme(
    id: 'confetti',
    name: 'Confetti',
    category: 'Boutique',
    primary: Color(0xFFD9534F),
    accent: Color(0xFFF59E0B),
    tint: Color(0xFFFFF6EB),
    motif: InvoiceLookMotif.dots,
  ),
  InvoiceLookTheme(
    id: 'checker',
    name: 'Checker',
    category: 'Modern',
    primary: Color(0xFF18181B),
    accent: Color(0xFF52525B),
    tint: Color(0xFFF4F4F5),
    motif: InvoiceLookMotif.checker,
  ),
  InvoiceLookTheme(
    id: 'boho',
    name: 'Boho',
    category: 'Boutique',
    primary: Color(0xFF8C4A32),
    accent: Color(0xFFD98A6C),
    tint: Color(0xFFFBF1EC),
    motif: InvoiceLookMotif.kraft,
  ),
  InvoiceLookTheme(
    id: 'atelier',
    name: 'Atelier',
    category: 'Boutique',
    primary: Color(0xFF332927),
    accent: Color(0xFFA07855),
    tint: Color(0xFFF8F4F0),
    motif: InvoiceLookMotif.doubleFrame,
  ),
  InvoiceLookTheme(
    id: 'dots',
    name: 'Dots',
    category: 'Modern',
    primary: Color(0xFF3949AB),
    accent: Color(0xFFF2765E),
    tint: Color(0xFFEEF1FC),
    motif: InvoiceLookMotif.dots,
  ),
  InvoiceLookTheme(
    id: 'cloud',
    name: 'Cloud',
    category: 'Classic',
    primary: Color(0xFF3B6B9B),
    accent: Color(0xFF7CAEE0),
    tint: Color(0xFFEFF6FD),
    motif: InvoiceLookMotif.clean,
  ),
  InvoiceLookTheme(
    id: 'daisy',
    name: 'Daisy',
    category: 'Boutique',
    primary: Color(0xFF9A6B12),
    accent: Color(0xFFEAB308),
    tint: Color(0xFFFEF9E7),
    motif: InvoiceLookMotif.pillHeader,
  ),
  InvoiceLookTheme(
    id: 'colour',
    name: 'Colour Pop',
    category: 'Modern',
    primary: Color(0xFF6D28D9),
    accent: Color(0xFFEC4899),
    tint: Color(0xFFF9EFFB),
    motif: InvoiceLookMotif.accentBar,
  ),
  InvoiceLookTheme(
    id: 'deluxe',
    name: 'Deluxe Gold',
    category: 'Classic',
    primary: Color(0xFF1C1917),
    accent: Color(0xFFC0841A),
    tint: Color(0xFFFAF6EE),
    motif: InvoiceLookMotif.doubleFrame,
  ),
  InvoiceLookTheme(
    id: 'frame',
    name: 'Frame',
    category: 'Classic',
    primary: Color(0xFF334155),
    accent: Color(0xFF64748B),
    tint: Color(0xFFF1F5F9),
    motif: InvoiceLookMotif.doubleFrame,
  ),
  InvoiceLookTheme(
    id: 'garden',
    name: 'Garden',
    category: 'Boutique',
    primary: Color(0xFF1E5631),
    accent: Color(0xFF76B947),
    tint: Color(0xFFEFF8EA),
    motif: InvoiceLookMotif.botanical,
  ),
  InvoiceLookTheme(
    id: 'geometric',
    name: 'Geometric',
    category: 'Modern',
    primary: Color(0xFF0F766E),
    accent: Color(0xFFF59E0B),
    tint: Color(0xFFE9F7F5),
    motif: InvoiceLookMotif.checker,
  ),
  InvoiceLookTheme(
    id: 'giftshop',
    name: 'Gift Shop',
    category: 'Boutique',
    primary: Color(0xFFB91C1C),
    accent: Color(0xFFFB7185),
    tint: Color(0xFFFEF1F2),
    motif: InvoiceLookMotif.dots,
  ),
  InvoiceLookTheme(
    id: 'line',
    name: 'Line Art',
    category: 'Classic',
    primary: Color(0xFF111827),
    accent: Color(0xFF4B5563),
    tint: Color(0xFFF9FAFB),
    motif: InvoiceLookMotif.clean,
  ),
  InvoiceLookTheme(
    id: 'pastel',
    name: 'Pastel',
    category: 'Boutique',
    primary: Color(0xFF4F6D7A),
    accent: Color(0xFF98C1D9),
    tint: Color(0xFFF0F6FA),
    motif: InvoiceLookMotif.pillHeader,
  ),
  InvoiceLookTheme(
    id: 'rose',
    name: 'Rose',
    category: 'Boutique',
    primary: Color(0xFF881337),
    accent: Color(0xFFF43F5E),
    tint: Color(0xFFFFF1F2),
    motif: InvoiceLookMotif.accentBar,
  ),
  InvoiceLookTheme(
    id: 'stamp',
    name: 'Stamp',
    category: 'Classic',
    primary: Color(0xFF283593),
    accent: Color(0xFFD84315),
    tint: Color(0xFFEEF0FA),
    motif: InvoiceLookMotif.checker,
  ),
];

InvoiceLookTheme findInvoiceLook(String? id) {
  return invoiceLookThemes.firstWhere(
    (t) => t.id == id,
    orElse: () => invoiceLookThemes.first, // modern default
  );
}

class InvoiceTemplateConfig {
  final InvoiceLayoutStyle layout;
  final String lookId;
  final String paperSize; // 'a4' | 'a5' | '80mm' | '58mm'
  final int? customColorValue;
  final bool showGstin;
  final bool showHsn;
  final bool showTaxBreakup;
  final bool showUpiQr;
  final bool showSignature;
  final String footerNote;

  const InvoiceTemplateConfig({
    this.layout = InvoiceLayoutStyle.a4Modern,
    this.lookId = 'modern',
    this.paperSize = 'a4',
    this.customColorValue,
    this.showGstin = true,
    this.showHsn = true,
    this.showTaxBreakup = true,
    this.showUpiQr = true,
    this.showSignature = true,
    this.footerNote = 'Thank you! Visit again.',
  });

  InvoiceLookTheme get look => findInvoiceLook(lookId);

  bool get isThermalPaper =>
      paperSize == '80mm' || paperSize == '58mm' || layout.isThermal;

  Color get effectivePrimary => look.isMonochrome
      ? const Color(0xFF111827)
      : (customColorValue != null ? Color(customColorValue!) : look.primary);

  Color get effectiveAccent => look.isMonochrome
      ? const Color(0xFF374151)
      : (customColorValue != null
            ? Color.lerp(Color(customColorValue!), Colors.white, 0.22)!
            : look.accent);

  Color get effectiveTint => look.isMonochrome
      ? const Color(0xFFF3F4F6)
      : (customColorValue != null
            ? Color.lerp(Color(customColorValue!), Colors.white, 0.90)!
            : look.tint);

  /// Parses `#RRGGBB` / `RRGGBB` strings into a Flutter [Color], returning null if invalid.
  static Color? parseHexColor(String input) {
    final cleaned = input.trim().replaceFirst('#', '');
    if (cleaned.length != 6) return null;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return null;
    return Color(0xFF000000 | parsed);
  }

  String get effectiveColorHex {
    final c = effectivePrimary;
    final rgb = c.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  String get paperDimensionsLabel {
    if (paperSize == '58mm' || layout == InvoiceLayoutStyle.thermal58mm) {
      return '58mm · Thermal Roll';
    }
    if (paperSize == '80mm' || layout == InvoiceLayoutStyle.thermal80mm) {
      return '80mm · Thermal Roll';
    }
    if (paperSize == 'a5') {
      return 'A5 · 148 × 210 mm';
    }
    return 'A4 · 210 × 297 mm';
  }

  InvoiceTemplateConfig copyWith({
    InvoiceLayoutStyle? layout,
    String? lookId,
    String? paperSize,
    int? customColorValue,
    bool clearCustomColor = false,
    bool? showGstin,
    bool? showHsn,
    bool? showTaxBreakup,
    bool? showUpiQr,
    bool? showSignature,
    String? footerNote,
  }) {
    return InvoiceTemplateConfig(
      layout: layout ?? this.layout,
      lookId: lookId ?? this.lookId,
      paperSize: paperSize ?? this.paperSize,
      customColorValue: clearCustomColor
          ? null
          : (customColorValue ?? this.customColorValue),
      showGstin: showGstin ?? this.showGstin,
      showHsn: showHsn ?? this.showHsn,
      showTaxBreakup: showTaxBreakup ?? this.showTaxBreakup,
      showUpiQr: showUpiQr ?? this.showUpiQr,
      showSignature: showSignature ?? this.showSignature,
      footerNote: footerNote ?? this.footerNote,
    );
  }

  String toJson() => jsonEncode({
    'layout': layout.id,
    'lookId': lookId,
    'paperSize': paperSize,
    if (customColorValue != null) 'customColorValue': customColorValue,
    'showGstin': showGstin,
    'showHsn': showHsn,
    'showTaxBreakup': showTaxBreakup,
    'showUpiQr': showUpiQr,
    'showSignature': showSignature,
    'footerNote': footerNote,
  });

  factory InvoiceTemplateConfig.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const InvoiceTemplateConfig();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      final layout = InvoiceLayoutStyle.fromId(m['layout'] as String?);
      final paper =
          (m['paperSize'] as String?) ??
          (layout == InvoiceLayoutStyle.thermal58mm
              ? '58mm'
              : (layout == InvoiceLayoutStyle.thermal80mm ? '80mm' : 'a4'));
      return InvoiceTemplateConfig(
        layout: layout,
        lookId: (m['lookId'] as String?) ?? 'modern',
        paperSize: paper,
        customColorValue: (m['customColorValue'] as num?)?.toInt(),
        showGstin: (m['showGstin'] as bool?) ?? true,
        showHsn: (m['showHsn'] as bool?) ?? true,
        showTaxBreakup: (m['showTaxBreakup'] as bool?) ?? true,
        showUpiQr: (m['showUpiQr'] as bool?) ?? true,
        showSignature: (m['showSignature'] as bool?) ?? true,
        footerNote: (m['footerNote'] as String?) ?? 'Thank you! Visit again.',
      );
    } catch (_) {
      return const InvoiceTemplateConfig();
    }
  }
}

/// Converts a numeric amount into readable words (Indian Rupee system for INR).
String formatAmountInWords(double amount, {String currencyCode = 'INR'}) {
  final whole = amount.round().abs();
  final unitLabel = switch (currencyCode.toUpperCase()) {
    'AED' => 'Dirhams',
    'SAR' => 'Riyals',
    'USD' => 'Dollars',
    'EUR' => 'Euros',
    'GBP' => 'Pounds',
    _ => 'Rupees',
  };
  if (whole == 0) return '$unitLabel Zero Only';

  const ones = [
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];
  const tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  String twoDigits(int n) {
    if (n < 20) return ones[n];
    final t = tens[n ~/ 10];
    final o = ones[n % 10];
    return o.isEmpty ? t : '$t $o';
  }

  String threeDigits(int n) {
    final h = n ~/ 100;
    final rem = n % 100;
    if (h == 0) return twoDigits(rem);
    if (rem == 0) return '${ones[h]} Hundred';
    return '${ones[h]} Hundred ${twoDigits(rem)}';
  }

  final parts = <String>[];
  var n = whole;
  final crore = n ~/ 10000000;
  n %= 10000000;
  final lakh = n ~/ 100000;
  n %= 100000;
  final thousand = n ~/ 1000;
  n %= 1000;
  if (crore > 0) parts.add('${twoDigits(crore)} Crore');
  if (lakh > 0) parts.add('${twoDigits(lakh)} Lakh');
  if (thousand > 0) parts.add('${twoDigits(thousand)} Thousand');
  if (n > 0) parts.add(threeDigits(n));

  return '$unitLabel ${parts.join(' ')} Only';
}

/// 8 Product / Packaging Label Styles inspired by Khazana `.fl.*` templates.
enum ProductLabelStyle {
  classic('classic', 'Classic Price Tag'),
  bold('bold', 'Bold Retail Tag'),
  kraft('kraft', 'Kraft Artisan Tag'),
  botanical('botanical', 'Fresh Botanical'),
  minimal('minimal', 'Clean Minimal'),
  sticker('sticker', 'Round Corner Sticker'),
  pharma('pharma', 'Pharma / Batch'),
  wholesale('wholesale', 'MRP + Pack / Box');

  final String id;
  final String label;
  const ProductLabelStyle(this.id, this.label);
}

class TaxRateSummary {
  final double taxRate;
  final double taxableValue;
  final double cgst;
  final double sgst;
  final double igst;

  const TaxRateSummary({
    required this.taxRate,
    required this.taxableValue,
    required this.cgst,
    required this.sgst,
    required this.igst,
  });

  double get totalTax => cgst + sgst + igst;
}

class HsnTaxSummary {
  final String hsnCode;
  final double taxRate;
  final double taxableValue;
  final double cgst;
  final double sgst;
  final double igst;

  const HsnTaxSummary({
    required this.hsnCode,
    required this.taxRate,
    required this.taxableValue,
    required this.cgst,
    required this.sgst,
    required this.igst,
  });

  double get totalTax => cgst + sgst + igst;
}

/// Groups invoice line items by GST rate for template tax summary sub-tables.
List<TaxRateSummary> computeTaxRateSummaries(List<InvoiceLineRecord> items) {
  final map = <double, _TaxBucket>{};
  for (final it in items) {
    final tax = it.cgst + it.sgst + it.igst;
    if (it.taxRate <= 0 && tax <= 0) continue;
    final taxable = (it.lineTotal - tax).clamp(0.0, double.infinity);
    final b = map.putIfAbsent(it.taxRate, () => _TaxBucket());
    b.taxable += taxable;
    b.cgst += it.cgst;
    b.sgst += it.sgst;
    b.igst += it.igst;
  }
  final rates = map.keys.toList()..sort();
  return [
    for (final r in rates)
      TaxRateSummary(
        taxRate: r,
        taxableValue: map[r]!.taxable,
        cgst: map[r]!.cgst,
        sgst: map[r]!.sgst,
        igst: map[r]!.igst,
      ),
  ];
}

/// Groups invoice line items by HSN/SAC code and GST rate for Traditional GST tables.
List<HsnTaxSummary> computeHsnSummaries(List<InvoiceLineRecord> items) {
  final map = <String, ({String hsn, double rate, _TaxBucket bucket})>{};
  for (final it in items) {
    final tax = it.cgst + it.sgst + it.igst;
    if (it.taxRate <= 0 && tax <= 0) continue;
    final taxable = (it.lineTotal - tax).clamp(0.0, double.infinity);
    final hsn = it.hsnCode.trim().isEmpty ? '-' : it.hsnCode.trim();
    final key = '$hsn|${it.taxRate}';
    final entry = map.putIfAbsent(
      key,
      () => (hsn: hsn, rate: it.taxRate, bucket: _TaxBucket()),
    );
    entry.bucket.taxable += taxable;
    entry.bucket.cgst += it.cgst;
    entry.bucket.sgst += it.sgst;
    entry.bucket.igst += it.igst;
  }
  final list = map.values.toList()..sort((a, b) => a.hsn.compareTo(b.hsn));
  return [
    for (final e in list)
      HsnTaxSummary(
        hsnCode: e.hsn,
        taxRate: e.rate,
        taxableValue: e.bucket.taxable,
        cgst: e.bucket.cgst,
        sgst: e.bucket.sgst,
        igst: e.bucket.igst,
      ),
  ];
}

class _TaxBucket {
  double taxable = 0;
  double cgst = 0;
  double sgst = 0;
  double igst = 0;
}
