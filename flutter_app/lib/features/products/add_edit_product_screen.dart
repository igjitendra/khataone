import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'product_icons.dart';

/// Khazana-style Add / Edit Product Screen (Screenshot 7):
/// Clean grouped cards for Identity (Category + Sold by), Price + Profit preview,
/// Barcode + Generate a code, Stock toggle & alerts, and expandable More details.
class AddEditProductScreen extends ConsumerStatefulWidget {
  final ProductItem? existing;
  const AddEditProductScreen({super.key, this.existing});

  @override
  ConsumerState<AddEditProductScreen> createState() =>
      _AddEditProductScreenState();
}

class _AddEditProductScreenState extends ConsumerState<AddEditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _catCtrl;
  late final TextEditingController _skuCtrl;
  late final TextEditingController _barcodeCtrl;
  late final TextEditingController _hsnCtrl;
  late final TextEditingController _unitCtrl;
  late final TextEditingController _packUnitCtrl;
  late final TextEditingController _packSizeCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _sellCtrl;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _stockCtrl;
  late final TextEditingController _lowAlertCtrl;

  double _taxRate = 0;
  bool _taxInclusive = true;
  bool _trackStock = true;
  bool _trackExpiry = false;
  bool _showMrpWholesale = false;
  bool _showPackBox = false;
  bool _showTaxHsn = false;
  String _expiryDate = '';
  late List<PriceTier> _tiers;

  static const _commonUnits = [
    'Piece',
    'pcs',
    'kg',
    'g',
    'ltr',
    'ml',
    'Pack',
    'Box',
    'Dozen',
  ];

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _catCtrl = TextEditingController(text: p?.category ?? 'General');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _hsnCtrl = TextEditingController(text: p?.hsnCode ?? '');
    _unitCtrl = TextEditingController(text: p?.unit ?? 'Piece');
    _packUnitCtrl = TextEditingController(text: p?.packUnit ?? '');
    _packSizeCtrl = TextEditingController(
      text: p != null ? '${p.packSize}' : '1',
    );
    _costCtrl = TextEditingController(
      text: p != null && p.costPrice > 0 ? '${p.costPrice}' : '',
    );
    _sellCtrl = TextEditingController(
      text: p != null && p.sellPrice > 0 ? '${p.sellPrice}' : '',
    );
    _mrpCtrl = TextEditingController(
      text: p != null && p.mrp > 0 ? '${p.mrp}' : '',
    );
    _stockCtrl = TextEditingController(
      text: p != null
          ? p.stockQty.toStringAsFixed(p.stockQty % 1 == 0 ? 0 : 1)
          : '0',
    );
    _lowAlertCtrl = TextEditingController(
      text: p != null ? p.lowStockAlert.toStringAsFixed(0) : '5',
    );
    _taxRate = p?.taxRate ?? 0;
    _taxInclusive = p?.taxInclusive ?? true;
    _trackStock = p == null || p.stockQty > 0 || p.lowStockAlert > 0;
    _trackExpiry = p?.trackExpiry ?? false;
    _expiryDate = p?.expiryDate ?? '';
    _tiers = [...(p?.priceTiers ?? [])];
    _showMrpWholesale = (p?.mrp ?? 0) > 0 || _tiers.isNotEmpty;
    _showPackBox = (p?.packUnit.isNotEmpty ?? false) && (p?.packSize ?? 1) > 1;
    _showTaxHsn = (p?.taxRate ?? 0) > 0 || (p?.hsnCode.isNotEmpty ?? false);
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _catCtrl,
      _skuCtrl,
      _barcodeCtrl,
      _hsnCtrl,
      _unitCtrl,
      _packUnitCtrl,
      _packSizeCtrl,
      _costCtrl,
      _sellCtrl,
      _mrpCtrl,
      _stockCtrl,
      _lowAlertCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _generateBarcode() {
    final rng = Random();
    final ts = DateTime.now().millisecondsSinceEpoch.toString().substring(6);
    final rand = (1000 + rng.nextInt(8999)).toString();
    setState(() {
      _barcodeCtrl.text = '890$ts$rand'.substring(0, 13);
    });
  }

  Future<void> _pickUnitSheet(bool isHi) async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.all(14),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Text(
                isHi ? 'बिक्री यूनिट चुनें' : 'Sold by',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            for (final u in _commonUnits)
              ListTile(
                title: Text(
                  u,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                trailing: _unitCtrl.text == u
                    ? const Icon(
                        Icons.check_circle,
                        color: KhataColors.brandIndigo,
                      )
                    : null,
                onTap: () => Navigator.pop(ctx, u),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _unitCtrl.text = picked);
  }

  Future<void> _pickCategoryDialog(bool isHi) async {
    final existingCats =
        (ref.read(productsProvider).valueOrNull ?? [])
            .map((p) => p.category)
            .where((c) => c.trim().isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    final customCtrl = TextEditingController(text: _catCtrl.text);

    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(ctx).viewInsets.bottom + 16,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isHi ? 'कैटेगरी चुनें या लिखें' : 'Category',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: customCtrl,
                    decoration: InputDecoration(
                      hintText: isHi ? 'नई कैटेगरी लिखें' : 'Type category',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, customCtrl.text.trim()),
                  child: Text(isHi ? 'सेट करें' : 'Set'),
                ),
              ],
            ),
            if (existingCats.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final c in existingCats)
                    ActionChip(
                      label: Text(c),
                      onPressed: () => Navigator.pop(ctx, c),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
    if (picked != null && picked.isNotEmpty) {
      setState(() => _catCtrl.text = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final isEdit = widget.existing != null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final sellVal = double.tryParse(_sellCtrl.text.trim()) ?? 0;
    final costVal = double.tryParse(_costCtrl.text.trim()) ?? 0;
    final profit = (sellVal > 0 && costVal > 0) ? (sellVal - costVal) : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isEdit
              ? (s.isHi ? 'प्रोडक्ट बदलें' : 'Edit product')
              : (s.isHi ? 'नया प्रोडक्ट' : 'Add product'),
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: KhataColors.danger),
              onPressed: () async {
                await ref
                    .read(productsProvider.notifier)
                    .deleteProduct(widget.existing!.id);
                if (context.mounted) Navigator.pop(context);
              },
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            // Card 1: Product Identity + Category + Sold By
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CategoryIconBadge(
                      category: _catCtrl.text,
                      size: 58,
                      iconSize: 28,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: s.isHi
                            ? 'प्रोडक्ट का नाम *'
                            : 'Product name *',
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.isHi ? 'कैटेगरी' : 'Category',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                              const SizedBox(height: 5),
                              _PickerPill(
                                icon: iconForCategory(_catCtrl.text),
                                label: _catCtrl.text,
                                isDark: isDark,
                                onTap: () => _pickCategoryDialog(s.isHi),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.isHi ? 'यूनिट (Sold by)' : 'Sold by',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                              const SizedBox(height: 5),
                              _PickerPill(
                                icon: Icons.tag_outlined,
                                label: _unitCtrl.text,
                                isDark: isDark,
                                onTap: () => _pickUnitSheet(s.isHi),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Card 2: Price + Cost + Profit
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.isHi ? 'कीमत (Price)' : 'Price',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _sellCtrl,
                      onChanged: (_) => setState(() {}),
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        labelText: s.isHi
                            ? 'बिक्री मूल्य *'
                            : 'Selling price *',
                        prefixText: '$symbol ',
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                      validator: (v) => double.tryParse(v ?? '') == null
                          ? 'Enter valid price'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _costCtrl,
                            onChanged: (_) => setState(() {}),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: s.isHi ? 'खरीद मूल्य' : 'Cost price',
                              prefixText: '$symbol ',
                              hintText: '0',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? KhataColors.darkSurface
                                  : KhataColors.lightBg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? KhataColors.darkSurface
                                  : KhataColors.lightBg,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? KhataColors.darkBorder
                                    : KhataColors.lightBorder,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.isHi ? 'मुनाफ़ा' : 'Profit',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                                Text(
                                  profit == null
                                      ? '—'
                                      : '$symbol${profit.toStringAsFixed(2)}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color: profit == null
                                        ? null
                                        : (profit >= 0
                                              ? KhataColors.emerald
                                              : KhataColors.danger),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Card 3: Barcode + Generate Code
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.isHi ? 'बारकोड (Barcode)' : 'Barcode',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _barcodeCtrl,
                            decoration: InputDecoration(
                              hintText: s.isHi
                                  ? 'कोड स्कैन करें या लिखें'
                                  : 'Scan or type a code',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? KhataColors.darkSurface
                                  : KhataColors.lightBg,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: KhataColors.brandIndigo,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () async {
                              final code = await context.push<String>(
                                '/scanner?pick=1',
                              );
                              if (code != null) {
                                setState(() => _barcodeCtrl.text = code);
                              }
                            },
                            child: const SizedBox(
                              width: 44,
                              height: 44,
                              child: Icon(
                                Icons.qr_code_scanner_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.softIndigo(isDark),
                          foregroundColor: isDark
                              ? KhataColors.navIndigoLight
                              : KhataColors.brandIndigo,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: _generateBarcode,
                        icon: const Icon(Icons.auto_awesome, size: 18),
                        label: Text(
                          s.isHi ? 'नया कोड बनाएँ' : 'Generate a code',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Card 4: Stock & Expiry
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Text(
                          s.isHi ? 'स्टॉक (Stock)' : 'Stock',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const Spacer(),
                        Switch(
                          value: _trackStock,
                          activeColor: KhataColors.brandIndigo,
                          onChanged: (v) => setState(() => _trackStock = v),
                        ),
                      ],
                    ),
                    if (_trackStock) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _stockCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: s.isHi ? 'मौजूदा स्टॉक' : 'In stock',
                                isDense: true,
                                filled: true,
                                fillColor: isDark
                                    ? KhataColors.darkSurface
                                    : KhataColors.lightBg,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _lowAlertCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: s.isHi
                                    ? 'कम स्टॉक अलर्ट'
                                    : 'Alert me below',
                                hintText: 'e.g. 5',
                                isDense: true,
                                filled: true,
                                fillColor: isDark
                                    ? KhataColors.darkSurface
                                    : KhataColors.lightBg,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.isHi
                              ? 'एक्सपायरी डेट ट्रैक करें'
                              : 'Track expiry dates',
                          style: const TextStyle(fontSize: 14),
                        ),
                        value: _trackExpiry,
                        onChanged: (v) => setState(() => _trackExpiry = v),
                      ),
                      if (_trackExpiry)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.event_outlined),
                          title: Text(
                            _expiryDate.isEmpty
                                ? (s.isHi
                                      ? 'एक्सपायरी डेट चुनें'
                                      : 'Select Expiry Date')
                                : 'Expiry: $_expiryDate',
                          ),
                          trailing: TextButton(
                            onPressed: _pickExpiryDate,
                            child: Text(s.isHi ? 'तारीख' : 'Pick Date'),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // More Details Section
            Text(
              s.isHi ? 'अन्य जानकारी (More details)' : 'More details',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    onTap: () =>
                        setState(() => _showMrpWholesale = !_showMrpWholesale),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: const Icon(
                        Icons.sell_outlined,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      s.isHi ? 'MRP व थोक मूल्य' : 'MRP & wholesale price',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(
                      _showMrpWholesale ? Icons.remove : Icons.add,
                    ),
                  ),
                  if (_showMrpWholesale)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TextFormField(
                            controller: _mrpCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: 'MRP ($symbol)',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                s.isHi
                                    ? 'थोक मूल्य स्तर'
                                    : 'Wholesale Price Tiers',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                              TextButton.icon(
                                onPressed: _showAddTierDialog,
                                icon: const Icon(Icons.add, size: 17),
                                label: Text(s.isHi ? 'जोड़ें' : 'Add Tier'),
                              ),
                            ],
                          ),
                          if (_tiers.isNotEmpty)
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                for (int i = 0; i < _tiers.length; i++)
                                  InputChip(
                                    label: Text(
                                      '${_tiers[i].minQty.toStringAsFixed(0)}+ → $symbol${_tiers[i].unitPrice.toStringAsFixed(2)}',
                                    ),
                                    onDeleted: () =>
                                        setState(() => _tiers.removeAt(i)),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    onTap: () => setState(() => _showPackBox = !_showPackBox),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: const Icon(
                        Icons.all_inbox_outlined,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      s.isHi ? 'बॉक्स या पैक में बेचें' : 'Sell by box or pack',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(_showPackBox ? Icons.remove : Icons.add),
                  ),
                  if (_showPackBox)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              controller: _packUnitCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Pack/Box Unit',
                                isDense: true,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _packSizeCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'Units per Pack',
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    onTap: () => setState(() => _showTaxHsn = !_showTaxHsn),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: const Icon(
                        Icons.percent_rounded,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      s.isHi ? 'GST स्लैब, HSN व SKU' : 'GST slab, HSN & SKU',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(_showTaxHsn ? Icons.remove : Icons.add),
                  ),
                  if (_showTaxHsn)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: TextFormField(
                                  controller: _skuCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'SKU',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _hsnCtrl,
                                  decoration: const InputDecoration(
                                    labelText: 'HSN / SAC',
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final rate in [0.0, 5.0, 12.0, 18.0, 28.0])
                                ChoiceChip(
                                  label: Text('${rate.toStringAsFixed(0)}%'),
                                  selected: _taxRate == rate,
                                  onSelected: (_) =>
                                      setState(() => _taxRate = rate),
                                ),
                            ],
                          ),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              s.isHi
                                  ? 'कीमत में टैक्स शामिल है'
                                  : 'Price includes tax (Inclusive)',
                              style: const TextStyle(fontSize: 13),
                            ),
                            value: _taxInclusive,
                            onChanged: (v) => setState(() => _taxInclusive = v),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
                shape: const StadiumBorder(),
              ),
              onPressed: _save,
              child: Text(
                isEdit
                    ? (s.isHi ? 'प्रोडक्ट अपडेट करें' : 'Update product')
                    : (s.isHi ? 'प्रोडक्ट सेव करें' : 'Save product'),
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

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: now.add(const Duration(days: 180)),
      firstDate: now.subtract(const Duration(days: 365)),
      lastDate: now.add(const Duration(days: 3650)),
    );
    if (picked != null) {
      setState(() {
        _expiryDate =
            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _showAddTierDialog() async {
    final qtyCtrl = TextEditingController(text: '10');
    final priceCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Wholesale Tier'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: qtyCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(labelText: 'Minimum Qty *'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: priceCtrl,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Unit Price at this Qty *',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final q = double.tryParse(qtyCtrl.text) ?? 0;
              final p = double.tryParse(priceCtrl.text) ?? 0;
              if (q > 0 && p > 0) {
                setState(() => _tiers.add(PriceTier(minQty: q, unitPrice: p)));
              }
              Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final biz = await ref.read(businessProvider.future);
    final item = ProductItem(
      id: widget.existing?.id ?? '',
      businessId: biz.id,
      category: _catCtrl.text.trim().isEmpty ? 'General' : _catCtrl.text.trim(),
      name: _nameCtrl.text.trim(),
      sku: _skuCtrl.text.trim(),
      barcode: _barcodeCtrl.text.trim(),
      hsnCode: _hsnCtrl.text.trim(),
      unit: _unitCtrl.text.trim().isEmpty ? 'Piece' : _unitCtrl.text.trim(),
      packUnit: _packUnitCtrl.text.trim(),
      packSize: double.tryParse(_packSizeCtrl.text) ?? 1.0,
      costPrice: double.tryParse(_costCtrl.text) ?? 0,
      sellPrice: double.tryParse(_sellCtrl.text) ?? 0,
      mrp: double.tryParse(_mrpCtrl.text) ?? 0,
      taxRate: _taxRate,
      taxInclusive: _taxInclusive,
      stockQty: _trackStock ? (double.tryParse(_stockCtrl.text) ?? 0) : 0,
      lowStockAlert: _trackStock
          ? (double.tryParse(_lowAlertCtrl.text) ?? 5)
          : 0,
      trackExpiry: _trackExpiry,
      expiryDate: _trackExpiry ? _expiryDate : '',
      priceTiers: _tiers,
    );
    await ref.read(productsProvider.notifier).saveProduct(item);
    if (mounted) Navigator.pop(context);
  }
}

class _PickerPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isDark;
  final VoidCallback onTap;

  const _PickerPill({
    required this.icon,
    required this.label,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: isDark ? KhataColors.darkSurface : KhataColors.lightBg,
      shape: StadiumBorder(
        side: BorderSide(
          color: isDark ? KhataColors.darkBorder : KhataColors.lightBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                icon,
                size: 16,
                color: isDark
                    ? KhataColors.navIndigoLight
                    : KhataColors.brandIndigo,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}
