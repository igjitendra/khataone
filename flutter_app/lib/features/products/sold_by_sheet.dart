import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class SoldByUnitOption {
  final String name;
  final String code;
  final IconData icon;
  const SoldByUnitOption({
    required this.name,
    this.code = '',
    required this.icon,
  });
}

const List<SoldByUnitOption> kSoldByUnits = [
  SoldByUnitOption(name: 'Piece', code: 'pc', icon: Icons.tag_rounded),
  SoldByUnitOption(name: 'Kg', icon: Icons.shopping_bag_outlined),
  SoldByUnitOption(name: 'Gram', code: 'g', icon: Icons.shopping_bag_outlined),
  SoldByUnitOption(name: 'Litre', code: 'L', icon: Icons.water_drop_outlined),
  SoldByUnitOption(name: 'ml', icon: Icons.water_drop_outlined),
  SoldByUnitOption(name: 'Dozen', code: '12', icon: Icons.tag_rounded),
  SoldByUnitOption(name: 'Pack', icon: Icons.inventory_2_outlined),
  SoldByUnitOption(name: 'Box', icon: Icons.inventory_2_outlined),
  SoldByUnitOption(name: 'Pair', code: '2', icon: Icons.tag_rounded),
  SoldByUnitOption(name: 'Set', icon: Icons.tag_rounded),
  SoldByUnitOption(name: 'Bottle', icon: Icons.local_drink_outlined),
  SoldByUnitOption(name: 'Bag', icon: Icons.shopping_bag_outlined),
  SoldByUnitOption(name: 'Roll', icon: Icons.album_outlined),
  SoldByUnitOption(name: 'Meter', code: 'm', icon: Icons.straighten_outlined),
  SoldByUnitOption(name: 'Feet', code: 'ft', icon: Icons.straighten_outlined),
];

/// Opens the Khazana-style "Sold by" unit picker sheet (Screenshot 3).
Future<String?> showSoldBySheet(
  BuildContext context, {
  required String currentUnit,
  required bool isHi,
}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) {
      String query = '';
      return StatefulBuilder(
        builder: (ctx, setModalState) {
          final filtered = kSoldByUnits
              .where(
                (u) =>
                    query.isEmpty ||
                    u.name.toLowerCase().contains(query) ||
                    u.code.toLowerCase().contains(query),
              )
              .toList();
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.72,
            maxChildSize: 0.9,
            minChildSize: 0.45,
            builder: (_, scrollCtrl) => Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isHi ? 'बिक्री यूनिट (Sold by)' : 'Sold by',
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Material(
                        color: isDark
                            ? KhataColors.darkCard
                            : const Color(0xFFF0F1F6),
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.pop(ctx),
                          child: const SizedBox(
                            width: 34,
                            height: 34,
                            child: Icon(Icons.close, size: 18),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: TextField(
                    onChanged: (v) =>
                        setModalState(() => query = v.trim().toLowerCase()),
                    decoration: InputDecoration(
                      hintText: isHi ? 'खोजें' : 'Search',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      filled: true,
                      fillColor: isDark
                          ? KhataColors.darkCard
                          : const Color(0xFFF3F4F8),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView.separated(
                    controller: scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final u = filtered[idx];
                      final selected =
                          u.name.toLowerCase() == currentUnit.toLowerCase() ||
                          (u.code.isNotEmpty &&
                              u.code.toLowerCase() ==
                                  currentUnit.toLowerCase()) ||
                          (u.name == 'Piece' &&
                              currentUnit.toLowerCase() == 'pcs');

                      return Material(
                        color: isDark ? KhataColors.darkCard : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => Navigator.pop(ctx, u.name),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: selected
                                    ? KhataColors.brandIndigo
                                    : (isDark
                                          ? KhataColors.darkBorder
                                          : KhataColors.lightBorder),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: KhataColors.softIndigo(isDark),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                    u.icon,
                                    size: 18,
                                    color: isDark
                                        ? KhataColors.navIndigoLight
                                        : KhataColors.brandIndigo,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    u.name,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: selected
                                          ? (isDark
                                                ? KhataColors.navIndigoLight
                                                : KhataColors.brandIndigo)
                                          : null,
                                    ),
                                  ),
                                ),
                                if (u.code.isNotEmpty) ...[
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? KhataColors.darkSurface
                                          : const Color(0xFFF1F2F7),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      u.code,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: isDark
                                            ? KhataColors.navInactive
                                            : KhataColors.mutedSlate,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                ],
                                Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: selected
                                        ? KhataColors.brandIndigo
                                        : Colors.transparent,
                                    border: Border.all(
                                      color: selected
                                          ? KhataColors.brandIndigo
                                          : (isDark
                                                ? KhataColors.darkBorder
                                                : const Color(0xFFD0D4E4)),
                                      width: 1.6,
                                    ),
                                  ),
                                  child: selected
                                      ? const Icon(
                                          Icons.check,
                                          size: 15,
                                          color: Colors.white,
                                        )
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      );
    },
  );
}

/// Khazana-style Quick "Add product" bottom sheet (Screenshot 4),
/// opened from Home -> Add Product, with "More details" jumping to the full page.
Future<void> showQuickAddProductSheet(
  BuildContext context,
  WidgetRef ref,
) async {
  final s = ref.read(stringsProvider);
  final biz = ref.read(businessProvider).valueOrNull;
  final symbol = biz?.currencySymbol ?? '₹';
  final existingCats =
      (ref.read(productsProvider).valueOrNull ?? [])
          .map((p) => p.category)
          .where((c) => c.trim().isNotEmpty)
          .toSet()
          .toList()
        ..sort();

  final nameCtrl = TextEditingController();
  final priceCtrl = TextEditingController();
  final barcodeCtrl = TextEditingController();
  String category = 'General';
  String unit = 'Piece';
  bool saving = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final canSave = nameCtrl.text.trim().isNotEmpty && !saving;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            12,
            18,
            MediaQuery.of(ctx).viewInsets.bottom + 18,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.isHi ? 'नया प्रोडक्ट' : 'Add product',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.pop(ctx);
                        context.push('/ready-list');
                      },
                      child: Text(
                        s.isHi ? 'तैयार लिस्ट' : 'Ready list',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Material(
                      color: isDark
                          ? KhataColors.darkCard
                          : const Color(0xFFF0F1F6),
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.pop(ctx),
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(Icons.close, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Product name
                TextField(
                  controller: nameCtrl,
                  onChanged: (_) => setModalState(() {}),
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: s.isHi ? 'प्रोडक्ट का नाम' : 'Product name',
                  ),
                ),
                const SizedBox(height: 10),

                // Category selector row
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () async {
                    final catCtrl = TextEditingController(
                      text: category == 'General' ? '' : category,
                    );
                    final chosen = await showDialog<String>(
                      context: ctx,
                      builder: (dCtx) => AlertDialog(
                        title: Text(s.isHi ? 'कैटेगरी' : 'Category'),
                        content: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TextField(
                              controller: catCtrl,
                              decoration: InputDecoration(
                                hintText: s.isHi
                                    ? 'कैटेगरी लिखें'
                                    : 'Type category',
                              ),
                            ),
                            if (existingCats.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final c in existingCats)
                                    ActionChip(
                                      label: Text(c),
                                      onPressed: () => Navigator.pop(dCtx, c),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(dCtx),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () =>
                                Navigator.pop(dCtx, catCtrl.text.trim()),
                            child: const Text('Set'),
                          ),
                        ],
                      ),
                    );
                    if (chosen != null && chosen.isNotEmpty) {
                      setModalState(() => category = chosen);
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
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
                        Icon(
                          Icons.grid_view_outlined,
                          size: 18,
                          color: isDark
                              ? KhataColors.navIndigoLight
                              : KhataColors.brandIndigo,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            category == 'General'
                                ? (s.isHi ? 'कैटेगरी' : 'Category')
                                : category,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: category == 'General'
                                  ? KhataColors.mutedSlate
                                  : null,
                            ),
                          ),
                        ),
                        const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Unit Segmented Strip: Piece | Set | Box | More v (Screenshot 4)
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark
                        ? KhataColors.darkCard
                        : const Color(0xFFF3F4F8),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    children: [
                      for (final u in ['Piece', 'Set', 'Box'])
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(20),
                            onTap: () => setModalState(() => unit = u),
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 9),
                              decoration: BoxDecoration(
                                color: unit == u
                                    ? KhataColors.brandIndigo
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                u,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: unit == u
                                      ? Colors.white
                                      : (isDark
                                            ? Colors.white70
                                            : const Color(0xFF1F2333)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: InkWell(
                          borderRadius: BorderRadius.circular(20),
                          onTap: () async {
                            final picked = await showSoldBySheet(
                              ctx,
                              currentUnit: unit,
                              isHi: s.isHi,
                            );
                            if (picked != null) {
                              setModalState(() => unit = picked);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            decoration: BoxDecoration(
                              color: !['Piece', 'Set', 'Box'].contains(unit)
                                  ? KhataColors.brandIndigo
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Flexible(
                                  child: Text(
                                    !['Piece', 'Set', 'Box'].contains(unit)
                                        ? unit
                                        : (s.isHi ? 'और' : 'More'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color:
                                          ![
                                            'Piece',
                                            'Set',
                                            'Box',
                                          ].contains(unit)
                                          ? Colors.white
                                          : (isDark
                                                ? Colors.white70
                                                : const Color(0xFF1F2333)),
                                    ),
                                  ),
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: !['Piece', 'Set', 'Box'].contains(unit)
                                      ? Colors.white
                                      : null,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Selling price
                TextField(
                  controller: priceCtrl,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    hintText: s.isHi ? 'बिक्री मूल्य' : 'Selling price',
                    suffixText: symbol,
                    suffixStyle: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Scan or type a code
                TextField(
                  controller: barcodeCtrl,
                  decoration: InputDecoration(
                    hintText: s.isHi
                        ? 'कोड स्कैन करें या लिखें'
                        : 'Scan or type a code',
                    prefixIcon: const Icon(Icons.qr_code_2_outlined, size: 20),
                    suffixIcon: IconButton(
                      icon: Icon(
                        Icons.qr_code_scanner_rounded,
                        color: isDark
                            ? KhataColors.navIndigoLight
                            : KhataColors.brandIndigo,
                      ),
                      onPressed: () async {
                        final code = await ctx.push<String>('/scanner?pick=1');
                        if (code != null && code.isNotEmpty) {
                          setModalState(() => barcodeCtrl.text = code);
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // More details -> full Add product screen (Screenshot 4)
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () {
                    final draft = ProductItem(
                      id: '',
                      businessId: biz?.id ?? '',
                      category: category,
                      name: nameCtrl.text.trim(),
                      barcode: barcodeCtrl.text.trim(),
                      unit: unit,
                      sellPrice: double.tryParse(priceCtrl.text.trim()) ?? 0.0,
                    );
                    Navigator.pop(ctx);
                    context.push('/product-form', extra: draft);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isDark
                            ? KhataColors.darkBorder
                            : const Color(0xFFD6DAE8),
                      ),
                      color: isDark
                          ? KhataColors.darkSurface
                          : const Color(0xFFFAFBFD),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: KhataColors.softIndigo(isDark),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.tune_rounded,
                            size: 18,
                            color: isDark
                                ? KhataColors.navIndigoLight
                                : KhataColors.brandIndigo,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.isHi ? 'अन्य जानकारी' : 'More details',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isDark
                                      ? KhataColors.navIndigoLight
                                      : KhataColors.brandIndigo,
                                ),
                              ),
                              Text(
                                s.isHi
                                    ? 'खरीद मूल्य, MRP, स्टॉक, GST'
                                    : 'Cost, MRP, stock, tax',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: KhataColors.mutedSlate,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: !canSave
                        ? null
                        : () async {
                            setModalState(() => saving = true);
                            final currentBiz = await ref.read(
                              businessProvider.future,
                            );
                            final price =
                                double.tryParse(priceCtrl.text.trim()) ?? 0.0;
                            final item = ProductItem(
                              id: '',
                              businessId: currentBiz.id,
                              category: category,
                              name: nameCtrl.text.trim(),
                              barcode: barcodeCtrl.text.trim(),
                              unit: unit,
                              sellPrice: price,
                              mrp: price,
                              stockQty: 0,
                              lowStockAlert: 5,
                            );
                            await ref
                                .read(productsProvider.notifier)
                                .saveProduct(item);
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    s.isHi
                                        ? 'प्रोडक्ट सेव हो गया: ${item.name}'
                                        : 'Saved product: ${item.name}',
                                  ),
                                ),
                              );
                            }
                          },
                    child: Text(
                      s.isHi ? 'सेव करें' : 'Save',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
