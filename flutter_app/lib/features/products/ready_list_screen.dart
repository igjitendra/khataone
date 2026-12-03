import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'product_icons.dart';

/// Khazana-style Pick Your Products Screen (Screenshots 1, 2, 3):
/// Search bar + niche switcher button, Category/Niche filter pills,
/// clean rounded catalog card with category icons, unit pills & circular checkmarks,
/// sticky indigo CTA, and "X items added -> Set prices now / Later" bottom sheet.
class ReadyListScreen extends ConsumerStatefulWidget {
  final String? initialNiche;
  final bool fromOnboarding;

  const ReadyListScreen({
    super.key,
    this.initialNiche,
    this.fromOnboarding = false,
  });

  @override
  ConsumerState<ReadyListScreen> createState() => _ReadyListScreenState();
}

class _ReadyListScreenState extends ConsumerState<ReadyListScreen> {
  String? _activeNicheId;
  String _search = '';
  String _selectedCatFilter = 'ALL';
  final Set<String> _selectedKeys = <String>{};
  final Map<String, ({double price, double stock})> _customMeta = {};
  bool _saving = false;

  String _itemKey(String nicheId, CatalogTemplateItem item) =>
      '$nicheId::${item.category}::${item.name}';

  @override
  void initState() {
    super.initState();
    _activeNicheId = widget.initialNiche;
  }

  Future<void> _showNichePickerSheet(String currentNicheId, bool isHi) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.72,
        maxChildSize: 0.9,
        minChildSize: 0.45,
        builder: (_, ctrl) => Column(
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isHi ? 'अपनी दुकान चुनें' : 'Choose shop type',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '${businessNiches.length}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: KhataColors.brandIndigo,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: ListView.separated(
                controller: ctrl,
                padding: const EdgeInsets.all(14),
                itemCount: businessNiches.length,
                separatorBuilder: (_, __) => const SizedBox(height: 6),
                itemBuilder: (_, idx) {
                  final n = businessNiches[idx];
                  final active = n.id == currentNicheId;
                  return ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: active ? KhataColors.softIndigo(isDark) : null,
                    leading: CircleAvatar(
                      backgroundColor: active
                          ? KhataColors.brandIndigo
                          : KhataColors.softIndigo(isDark),
                      child: Icon(
                        n.icon,
                        size: 20,
                        color: active ? Colors.white : KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      n.label(isHi),
                      style: TextStyle(
                        fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                      ),
                    ),
                    trailing: active
                        ? const Icon(
                            Icons.check_circle,
                            color: KhataColors.brandIndigo,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, n.id),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null && picked != currentNicheId) {
      setState(() {
        _activeNicheId = picked;
        _selectedCatFilter = 'ALL';
      });
    }
  }

  Future<void> _showCategoryPickerSheet(
    List<CatalogTemplateCategory> categories,
    bool isHi,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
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
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isHi ? 'कैटेगरी चुनें' : 'Select category',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.all(14),
                children: [
                  ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: _selectedCatFilter == 'ALL'
                        ? KhataColors.softIndigo(isDark)
                        : null,
                    title: Text(
                      isHi ? 'सभी कैटेगरी' : 'All categories',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    trailing: _selectedCatFilter == 'ALL'
                        ? const Icon(
                            Icons.check_circle,
                            color: KhataColors.brandIndigo,
                          )
                        : null,
                    onTap: () => Navigator.pop(ctx, 'ALL'),
                  ),
                  const SizedBox(height: 4),
                  for (final cat in categories)
                    ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      tileColor: _selectedCatFilter == cat.name
                          ? KhataColors.softIndigo(isDark)
                          : null,
                      leading: CategoryIconBadge(
                        category: cat.name,
                        size: 36,
                        iconSize: 18,
                      ),
                      title: Text(
                        cat.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      trailing: Text(
                        '${cat.items.length}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          color: KhataColors.mutedSlate,
                        ),
                      ),
                      onTap: () => Navigator.pop(ctx, cat.name),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
    if (picked != null) {
      setState(() => _selectedCatFilter = picked);
    }
  }

  Future<void> _commitSelected(
    String nicheId,
    List<CatalogTemplateCategory> categories,
  ) async {
    if (_selectedKeys.isEmpty) return;
    setState(() => _saving = true);
    try {
      final biz = await ref.read(businessProvider.future);
      final toSave = <ProductItem>[];

      for (final cat in categories) {
        for (final item in cat.items) {
          final key = _itemKey(nicheId, item);
          if (!_selectedKeys.contains(key)) continue;
          final meta = _customMeta[key];
          final price = meta?.price ?? 0.0;
          final stock = meta?.stock ?? 10.0;
          toSave.add(
            ProductItem(
              id: '',
              businessId: biz.id,
              category: item.category,
              name: item.name,
              hsnCode: item.hsnCode,
              unit: item.unit,
              costPrice: price > 0
                  ? (price * 0.85 * 100).roundToDouble() / 100.0
                  : 0.0,
              sellPrice: price,
              mrp: price,
              taxRate: item.taxRate,
              taxInclusive: true,
              stockQty: stock,
              lowStockAlert: 5.0,
              trackExpiry: item.trackExpiry,
            ),
          );
        }
      }

      await ref.read(productsProvider.notifier).saveProductsBatch(toSave);
      await ref.read(businessProvider.notifier).setNiche(nicheId);

      if (!mounted) return;
      final s = ref.read(stringsProvider);
      final unpricedCount = toSave.where((p) => p.sellPrice <= 0).length;

      if (unpricedCount > 0) {
        final goSetPrices = await _showAddedPricesSheet(
          context,
          addedCount: toSave.length,
          isHi: s.isHi,
        );
        if (!mounted) return;
        if (goSetPrices == true) {
          if (widget.fromOnboarding) {
            context.go('/home');
          } else {
            Navigator.of(context).pop(true);
          }
          context.push('/set-prices');
          return;
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.isHi
                  ? '${toSave.length} प्रोडक्ट्स दुकान में जुड़ गए!'
                  : 'Added ${toSave.length} products to your shop!',
            ),
          ),
        );
      }

      if (widget.fromOnboarding) {
        context.go('/home');
      } else {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool?> _showAddedPricesSheet(
    BuildContext context, {
    required int addedCount,
    required bool isHi,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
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
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: KhataColors.softEmerald(isDark),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_circle_outline,
                    color: KhataColors.emerald,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isHi
                            ? '$addedCount आइटम जुड़ गए'
                            : '$addedCount items added',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isHi
                            ? 'इनकी कीमत अभी सेट नहीं है। अभी सभी की कीमत लिखें, या बेचते समय डालें।'
                            : 'They don’t have prices yet. Set them all now, or type each price the first time you sell it.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: isDark
                              ? KhataColors.navInactive
                              : KhataColors.mutedSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  isHi ? 'अभी कीमत सेट करें' : 'Set prices now',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  isHi ? 'बाद में' : 'Later',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final savedNiche =
        ref.watch(businessNicheProvider).valueOrNull ?? 'grocery';
    final existingProducts = ref.watch(productsProvider).valueOrNull ?? [];
    final existingNames = existingProducts
        .map((e) => e.name.trim().toLowerCase())
        .toSet();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final nicheId = _activeNicheId ?? savedNiche;
    final nicheInfo = findBusinessNiche(nicheId);
    final categories = getCatalogCategoriesForNiche(nicheId);

    final q = _search.trim().toLowerCase();
    final flatEntries = <({String category, CatalogTemplateItem item})>[];
    for (final cat in categories) {
      if (_selectedCatFilter != 'ALL' && cat.name != _selectedCatFilter) {
        continue;
      }
      for (final item in cat.items) {
        if (q.isEmpty ||
            cat.name.toLowerCase().contains(q) ||
            item.name.toLowerCase().contains(q)) {
          flatEntries.add((category: cat.name, item: item));
        }
      }
    }

    final currentNicheSelectedCount = categories
        .expand((c) => c.items)
        .where((it) => _selectedKeys.contains(_itemKey(nicheId, it)))
        .length;

    final visibleKeys = [
      for (final e in flatEntries) _itemKey(nicheId, e.item),
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            Text(
              s.isHi ? 'प्रोडक्ट चुनें' : 'Pick your products',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 19),
            ),
            if (currentNicheSelectedCount > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: KhataColors.softIndigo(isDark),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '$currentNicheSelectedCount',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? KhataColors.navIndigoLight
                        : KhataColors.brandIndigo,
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          if (visibleKeys.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() {
                  final allChecked = visibleKeys.every(_selectedKeys.contains);
                  if (allChecked) {
                    _selectedKeys.removeAll(visibleKeys);
                  } else {
                    _selectedKeys.addAll(visibleKeys);
                  }
                });
              },
              child: Text(
                visibleKeys.every(_selectedKeys.contains)
                    ? (s.isHi ? 'हटाएँ' : 'Clear')
                    : (s.isHi ? 'सब चुनें' : 'Select all'),
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          if (widget.fromOnboarding)
            TextButton(
              onPressed: _saving ? null : () => context.go('/home'),
              child: Text(s.skipForNow),
            ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar + Niche Switcher Icon Button (Screenshot 1 & 2)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (v) => setState(() => _search = v),
                    decoration: InputDecoration(
                      hintText: s.isHi
                          ? 'प्रोडक्ट या कैटेगरी खोजें'
                          : 'Search brand or product',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide(
                          color: isDark
                              ? KhataColors.darkBorder
                              : KhataColors.lightBorder,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Material(
                  color: isDark ? KhataColors.darkCard : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () => _showNichePickerSheet(nicheId, s.isHi),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isDark
                              ? KhataColors.darkBorder
                              : KhataColors.lightBorder,
                        ),
                      ),
                      child: Icon(
                        nicheInfo.icon,
                        color: isDark
                            ? KhataColors.navIndigoLight
                            : KhataColors.brandIndigo,
                        size: 21,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Filter Pills ("Shop type v" & "Category v")
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Row(
              children: [
                _FilterPillButton(
                  icon: Icons.storefront_outlined,
                  label: nicheInfo.label(s.isHi),
                  active: true,
                  onTap: () => _showNichePickerSheet(nicheId, s.isHi),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: _FilterPillButton(
                    icon: Icons.grid_view_outlined,
                    label: _selectedCatFilter == 'ALL'
                        ? (s.isHi ? 'कैटेगरी' : 'Category')
                        : _selectedCatFilter,
                    active: _selectedCatFilter != 'ALL',
                    onTap: () => _showCategoryPickerSheet(categories, s.isHi),
                  ),
                ),
              ],
            ),
          ),

          // Rounded Catalog List Card
          Expanded(
            child: flatEntries.isEmpty
                ? Center(
                    child: Text(
                      s.isHi
                          ? 'कोई आइटम नहीं मिला'
                          : 'No matching catalog items',
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Card(
                      clipBehavior: Clip.antiAlias,
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemCount: flatEntries.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 68,
                          color: isDark
                              ? KhataColors.darkBorder
                              : KhataColors.lightBorder,
                        ),
                        itemBuilder: (_, idx) {
                          final entry = flatEntries[idx];
                          final item = entry.item;
                          final key = _itemKey(nicheId, item);
                          final selected = _selectedKeys.contains(key);
                          final alreadyInShop = existingNames.contains(
                            item.name.trim().toLowerCase(),
                          );
                          return InkWell(
                            onTap: () {
                              setState(() {
                                if (selected) {
                                  _selectedKeys.remove(key);
                                } else {
                                  _selectedKeys.add(key);
                                }
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              child: Row(
                                children: [
                                  CategoryIconBadge(
                                    category: entry.category,
                                    size: 40,
                                    iconSize: 20,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.name,
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: selected
                                                ? FontWeight.w700
                                                : FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: isDark
                                                    ? KhataColors.darkSurface
                                                    : const Color(0xFFF0F1F6),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                item.unit,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w600,
                                                  color: isDark
                                                      ? KhataColors.navInactive
                                                      : KhataColors.mutedSlate,
                                                ),
                                              ),
                                            ),
                                            if (alreadyInShop)
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color:
                                                      KhataColors.softEmerald(
                                                        isDark,
                                                      ),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                child: const Text(
                                                  'Added',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w700,
                                                    color: KhataColors.emerald,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 140),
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
                          );
                        },
                      ),
                    ),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
                shape: const StadiumBorder(),
              ),
              onPressed: (_saving || currentNicheSelectedCount == 0)
                  ? null
                  : () => _commitSelected(nicheId, categories),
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
                      currentNicheSelectedCount == 0
                          ? (s.isHi ? 'प्रोडक्ट चुनें' : 'Select items to add')
                          : (s.isHi
                                ? '$currentNicheSelectedCount आइटम जोड़ें'
                                : 'Add $currentNicheSelectedCount items'),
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
  }
}

class _FilterPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _FilterPillButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? KhataColors.darkCard : Colors.white,
      shape: StadiumBorder(
        side: BorderSide(
          color: active
              ? KhataColors.brandIndigo.withOpacity(0.45)
              : (isDark ? KhataColors.darkBorder : KhataColors.lightBorder),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: isDark
                    ? KhataColors.navIndigoLight
                    : KhataColors.brandIndigo,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
