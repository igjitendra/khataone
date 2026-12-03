import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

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

  Future<void> _editItemPriceStock(
    BuildContext context,
    String key,
    CatalogTemplateItem item,
    String symbol,
  ) async {
    final s = ref.read(stringsProvider);
    final existing = _customMeta[key];
    final priceCtrl = TextEditingController(
      text: existing != null && existing.price > 0
          ? existing.price.toStringAsFixed(0)
          : '',
    );
    final stockCtrl = TextEditingController(
      text: existing != null ? existing.stock.toStringAsFixed(0) : '10',
    );

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: priceCtrl,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText:
                    '${s.isHi ? 'बिक्री मूल्य' : 'Selling Price'} ($symbol)',
                hintText: '0',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: stockCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText:
                    '${s.isHi ? 'शुरुआती स्टॉक' : 'Opening Stock'} (${item.unit})',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Apply'),
          ),
        ],
      ),
    );

    if (ok == true) {
      final p = double.tryParse(priceCtrl.text.trim()) ?? 0.0;
      final st = double.tryParse(stockCtrl.text.trim()) ?? 10.0;
      setState(() {
        _customMeta[key] = (price: p < 0 ? 0 : p, stock: st < 0 ? 0 : st);
        _selectedKeys.add(key);
      });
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            s.isHi
                ? '${toSave.length} प्रोडक्ट्स दुकान में जुड़ गए!'
                : 'Added ${toSave.length} products to your shop!',
          ),
        ),
      );
      if (widget.fromOnboarding) {
        context.go('/home');
      } else {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final savedNiche =
        ref.watch(businessNicheProvider).valueOrNull ?? 'grocery';
    final existingProducts = ref.watch(productsProvider).valueOrNull ?? [];
    final existingNames = existingProducts
        .map((e) => e.name.trim().toLowerCase())
        .toSet();

    final nicheId = _activeNicheId ?? savedNiche;
    final nicheInfo = findBusinessNiche(nicheId);
    final categories = getCatalogCategoriesForNiche(nicheId);
    final totalCatalogItems = categories.fold<int>(
      0,
      (sum, c) => sum + c.items.length,
    );

    final q = _search.trim().toLowerCase();
    final visibleCategories = categories.where((cat) {
      if (_selectedCatFilter != 'ALL' && cat.name != _selectedCatFilter)
        return false;
      if (q.isEmpty) return true;
      return cat.name.toLowerCase().contains(q) ||
          cat.items.any((it) => it.name.toLowerCase().contains(q));
    }).toList();

    final visibleKeys = <String>[
      for (final cat in visibleCategories)
        for (final item in cat.items)
          if (q.isEmpty ||
              cat.name.toLowerCase().contains(q) ||
              item.name.toLowerCase().contains(q))
            _itemKey(nicheId, item),
    ];

    final currentNicheSelectedCount = categories
        .expand((c) => c.items)
        .where((it) => _selectedKeys.contains(_itemKey(nicheId, it)))
        .length;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              s.isHi ? 'तैयार प्रोडक्ट्स चुनें' : 'Pick your products',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              '${nicheInfo.label(s.isHi)} • $totalCatalogItems ${s.isHi ? 'आइटम उपलब्ध' : 'ready items'}',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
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
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // Business Niche Selector strip
          SizedBox(
            height: 48,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              scrollDirection: Axis.horizontal,
              itemCount: businessNiches.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final n = businessNiches[idx];
                final active = n.id == nicheId;
                return ChoiceChip(
                  avatar: Icon(
                    n.icon,
                    size: 16,
                    color: active ? KhataColors.brandIndigo : null,
                  ),
                  label: Text(n.label(s.isHi)),
                  selected: active,
                  onSelected: (_) => setState(() {
                    _activeNicheId = n.id;
                    _selectedCatFilter = 'ALL';
                  }),
                );
              },
            ),
          ),

          // Search Box
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
            child: TextField(
              onChanged: (v) => setState(() => _search = v),
              decoration: InputDecoration(
                hintText: s.isHi
                    ? '${nicheInfo.labelEn} लिस्ट में से आइटम खोजें...'
                    : 'Search ${nicheInfo.labelEn} ready list...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
            ),
          ),

          // Category Filter Chips
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    label: Text(s.allCategories),
                    selected: _selectedCatFilter == 'ALL',
                    onSelected: (_) =>
                        setState(() => _selectedCatFilter = 'ALL'),
                  ),
                ),
                for (final cat in categories)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      label: Text('${cat.name} (${cat.items.length})'),
                      selected: _selectedCatFilter == cat.name,
                      onSelected: (_) => setState(() {
                        _selectedCatFilter = _selectedCatFilter == cat.name
                            ? 'ALL'
                            : cat.name;
                      }),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Categorized Selectable Items
          Expanded(
            child: visibleCategories.isEmpty
                ? Center(
                    child: Text(
                      s.isHi
                          ? 'कोई आइटम नहीं मिला'
                          : 'No matching catalog items',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                    itemCount: visibleCategories.length,
                    itemBuilder: (_, cIdx) {
                      final cat = visibleCategories[cIdx];
                      final filteredItems =
                          q.isEmpty || cat.name.toLowerCase().contains(q)
                          ? cat.items
                          : cat.items
                                .where(
                                  (it) => it.name.toLowerCase().contains(q),
                                )
                                .toList();

                      final catKeys = [
                        for (final it in filteredItems) _itemKey(nicheId, it),
                      ];
                      final catSelectedCount = catKeys
                          .where(_selectedKeys.contains)
                          .length;
                      final allCatSelected =
                          catKeys.isNotEmpty &&
                          catSelectedCount == catKeys.length;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Card(
                          clipBehavior: Clip.antiAlias,
                          child: ExpansionTile(
                            key: PageStorageKey(
                              '$nicheId:${cat.name}:${_selectedCatFilter == cat.name}',
                            ),
                            initiallyExpanded:
                                cIdx < 2 ||
                                q.isNotEmpty ||
                                _selectedCatFilter != 'ALL',
                            title: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    cat.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                Text(
                                  '$catSelectedCount/${filteredItems.length}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: KhataColors.brandIndigo,
                                  ),
                                ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      if (allCatSelected) {
                                        _selectedKeys.removeAll(catKeys);
                                      } else {
                                        _selectedKeys.addAll(catKeys);
                                      }
                                    });
                                  },
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    child: Text(
                                      allCatSelected
                                          ? (s.isHi ? 'सब हटाएँ' : 'None')
                                          : (s.isHi ? 'सब चुनें' : 'All'),
                                      style: const TextStyle(
                                        color: KhataColors.brandIndigo,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                                const Icon(Icons.expand_more),
                              ],
                            ),
                            children: [
                              const Divider(height: 1),
                              for (final item in filteredItems)
                                _CatalogItemTile(
                                  item: item,
                                  symbol: symbol,
                                  selected: _selectedKeys.contains(
                                    _itemKey(nicheId, item),
                                  ),
                                  alreadyInShop: existingNames.contains(
                                    item.name.trim().toLowerCase(),
                                  ),
                                  customMeta:
                                      _customMeta[_itemKey(nicheId, item)],
                                  onToggle: () {
                                    final k = _itemKey(nicheId, item);
                                    setState(() {
                                      if (_selectedKeys.contains(k)) {
                                        _selectedKeys.remove(k);
                                      } else {
                                        _selectedKeys.add(k);
                                      }
                                    });
                                  },
                                  onEditPrice: () => _editItemPriceStock(
                                    context,
                                    _itemKey(nicheId, item),
                                    item,
                                    symbol,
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
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(
                color: Theme.of(context).dividerColor.withOpacity(0.25),
              ),
            ),
          ),
          child: Row(
            children: [
              if (widget.fromOnboarding)
                TextButton(
                  onPressed: _saving ? null : () => context.go('/home'),
                  child: Text(s.skipForNow),
                )
              else
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$currentNicheSelectedCount ${s.isHi ? 'चुने गए' : 'selected'}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      s.isHi
                          ? 'दाम बदलने के लिए ₹ पर टैप करें'
                          : 'Tap ₹ chip to set price',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: (_saving || currentNicheSelectedCount == 0)
                        ? null
                        : () => _commitSelected(nicheId, categories),
                    icon: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.playlist_add_check),
                    label: Text(
                      currentNicheSelectedCount == 0
                          ? (s.isHi ? 'प्रोडक्ट चुनें' : 'Select items to add')
                          : (s.isHi
                                ? '$currentNicheSelectedCount आइटम जोड़ें'
                                : 'Add $currentNicheSelectedCount items'),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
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

class _CatalogItemTile extends StatelessWidget {
  final CatalogTemplateItem item;
  final String symbol;
  final bool selected;
  final bool alreadyInShop;
  final ({double price, double stock})? customMeta;
  final VoidCallback onToggle;
  final VoidCallback onEditPrice;

  const _CatalogItemTile({
    required this.item,
    required this.symbol,
    required this.selected,
    required this.alreadyInShop,
    required this.customMeta,
    required this.onToggle,
    required this.onEditPrice,
  });

  @override
  Widget build(BuildContext context) {
    final hasPrice = customMeta != null && customMeta!.price > 0;
    return ListTile(
      dense: true,
      onTap: onToggle,
      leading: Checkbox(
        value: selected,
        activeColor: KhataColors.brandIndigo,
        onChanged: (_) => onToggle(),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              item.name,
              style: TextStyle(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
          if (alreadyInShop)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: KhataColors.emerald.withOpacity(0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Added',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: KhataColors.emerald,
                ),
              ),
            ),
        ],
      ),
      subtitle: Text(
        '${item.unit}${item.hsnCode.isNotEmpty ? ' • HSN ${item.hsnCode}' : ''} • ${item.taxRate.toStringAsFixed(0)}% GST',
        style: const TextStyle(fontSize: 11),
      ),
      trailing: ActionChip(
        visualDensity: VisualDensity.compact,
        onPressed: onEditPrice,
        label: Text(
          hasPrice
              ? '$symbol${customMeta!.price.toStringAsFixed(0)}'
              : 'Set $symbol',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: hasPrice ? KhataColors.emerald : KhataColors.brandIndigo,
          ),
        ),
      ),
    );
  }
}
