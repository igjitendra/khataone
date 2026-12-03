import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'product_icons.dart';

/// Khazana-style Bulk Set Prices screen (Screenshot 4):
/// Switch between "No price" and "All items", enter selling prices inline, and Save in one tap.
class SetPricesScreen extends ConsumerStatefulWidget {
  const SetPricesScreen({super.key});

  @override
  ConsumerState<SetPricesScreen> createState() => _SetPricesScreenState();
}

class _SetPricesScreenState extends ConsumerState<SetPricesScreen> {
  bool _onlyUnpriced = true;
  bool _saving = false;
  final Map<String, TextEditingController> _controllers = {};
  final Set<String> _dirtyIds = {};

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  TextEditingController _ctrlFor(ProductItem p) {
    return _controllers.putIfAbsent(
      p.id,
      () => TextEditingController(
        text: p.sellPrice > 0
            ? p.sellPrice.toStringAsFixed(p.sellPrice % 1 == 0 ? 0 : 2)
            : '',
      ),
    );
  }

  Future<void> _saveAll(List<ProductItem> allProducts) async {
    if (_dirtyIds.isEmpty) return;
    setState(() => _saving = true);
    try {
      final toUpdate = <ProductItem>[];
      for (final p in allProducts) {
        if (!_dirtyIds.contains(p.id)) continue;
        final ctrl = _controllers[p.id];
        final val = double.tryParse(ctrl?.text.trim() ?? '') ?? 0.0;
        if (val < 0) continue;
        toUpdate.add(
          p.copyWith(
            sellPrice: val,
            mrp: p.mrp > 0 ? p.mrp : val,
            costPrice: p.costPrice > 0
                ? p.costPrice
                : (val > 0 ? (val * 0.85 * 100).roundToDouble() / 100.0 : 0.0),
          ),
        );
      }

      if (toUpdate.isNotEmpty) {
        await ref.read(productsProvider.notifier).saveProductsBatch(toUpdate);
      }

      if (!mounted) return;
      final s = ref.read(stringsProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isHi
                ? '${toUpdate.length} आइटम की कीमत सेव हो गई!'
                : 'Updated prices for ${toUpdate.length} items!',
          ),
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final productsAsync = ref.watch(productsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return productsAsync.when(
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, _) => Scaffold(body: Center(child: Text('Error: $e'))),
      data: (allProducts) {
        final unpriced = allProducts.where((p) => p.sellPrice <= 0).toList();
        final visible = _onlyUnpriced ? unpriced : allProducts;

        return Scaffold(
          appBar: AppBar(
            title: Text(
              s.isHi ? 'कीमत सेट करें' : 'Set prices',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          body: Column(
            children: [
              // Segmented Toggle ("No price · N" | "All items")
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? KhataColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isDark
                          ? KhataColors.darkBorder
                          : KhataColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SegmentPill(
                          label: s.isHi
                              ? 'बिना कीमत · ${unpriced.length}'
                              : 'No price · ${unpriced.length}',
                          active: _onlyUnpriced,
                          onTap: () => setState(() => _onlyUnpriced = true),
                        ),
                      ),
                      Expanded(
                        child: _SegmentPill(
                          label: s.isHi
                              ? 'सभी आइटम (${allProducts.length})'
                              : 'All items',
                          active: !_onlyUnpriced,
                          onTap: () => setState(() => _onlyUnpriced = false),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Info Banner
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: KhataColors.softIndigo(isDark),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.sell_outlined,
                        color: isDark
                            ? KhataColors.navIndigoLight
                            : KhataColors.brandIndigo,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          s.isHi
                              ? 'एक ही जगह सभी आइटम की बिक्री कीमत लिखें — डेटा आपके फ़ोन में सेव रहता है।'
                              : 'Quickly enter selling prices for your items in one place. Saved offline on your device.',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: isDark
                                ? Colors.white.withOpacity(0.88)
                                : KhataColors.brandNavy,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // Price List
              Expanded(
                child: visible.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              size: 48,
                              color: KhataColors.emerald,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              s.isHi
                                  ? 'सभी प्रोडक्ट्स की कीमत सेट है!'
                                  : 'All products have selling prices!',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 8),
                            TextButton(
                              onPressed: () =>
                                  setState(() => _onlyUnpriced = false),
                              child: Text(
                                s.isHi ? 'सभी आइटम देखें' : 'Show all items',
                              ),
                            ),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        itemCount: visible.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final item = visible[idx];
                          final ctrl = _ctrlFor(item);
                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  CategoryIconBadge(
                                    category: item.category,
                                    size: 40,
                                    iconSize: 20,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 15,
                                          ),
                                        ),
                                        Text(
                                          '${item.category} • ${item.unit}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: isDark
                                                ? KhataColors.navInactive
                                                : KhataColors.mutedSlate,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  SizedBox(
                                    width: 106,
                                    child: TextField(
                                      controller: ctrl,
                                      textAlign: TextAlign.right,
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      onChanged: (_) => setState(
                                        () => _dirtyIds.add(item.id),
                                      ),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                      ),
                                      decoration: InputDecoration(
                                        prefixText: '$symbol ',
                                        hintText: '0',
                                        isDense: true,
                                        filled: true,
                                        fillColor: isDark
                                            ? KhataColors.darkSurface
                                            : KhataColors.lightBg,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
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
              ),
            ],
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
              child: SizedBox(
                height: 50,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                    shape: const StadiumBorder(),
                  ),
                  onPressed: (_saving || _dirtyIds.isEmpty)
                      ? null
                      : () => _saveAll(allProducts),
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          s.isHi ? 'सेव करें' : 'Save',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SegmentPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _SegmentPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? KhataColors.brandIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : (isDark ? KhataColors.navInactive : KhataColors.mutedSlate),
          ),
        ),
      ),
    );
  }
}
