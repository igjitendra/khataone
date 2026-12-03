import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';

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
  bool _trackExpiry = false;
  String _expiryDate = '';
  late List<PriceTier> _tiers;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _catCtrl = TextEditingController(text: p?.category ?? 'General');
    _skuCtrl = TextEditingController(text: p?.sku ?? '');
    _barcodeCtrl = TextEditingController(text: p?.barcode ?? '');
    _hsnCtrl = TextEditingController(text: p?.hsnCode ?? '');
    _unitCtrl = TextEditingController(text: p?.unit ?? 'pcs');
    _packUnitCtrl = TextEditingController(text: p?.packUnit ?? '');
    _packSizeCtrl = TextEditingController(
      text: p != null ? '${p.packSize}' : '1',
    );
    _costCtrl = TextEditingController(text: p != null ? '${p.costPrice}' : '0');
    _sellCtrl = TextEditingController(text: p != null ? '${p.sellPrice}' : '');
    _mrpCtrl = TextEditingController(text: p != null ? '${p.mrp}' : '0');
    _stockCtrl = TextEditingController(text: p != null ? '${p.stockQty}' : '0');
    _lowAlertCtrl = TextEditingController(
      text: p != null ? '${p.lowStockAlert}' : '5',
    );
    _taxRate = p?.taxRate ?? 0;
    _taxInclusive = p?.taxInclusive ?? true;
    _trackExpiry = p?.trackExpiry ?? false;
    _expiryDate = p?.expiryDate ?? '';
    _tiers = [...(p?.priceTiers ?? [])];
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

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final isEdit = widget.existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? s.editProduct : s.addProduct),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline),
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
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameCtrl,
              decoration: InputDecoration(
                labelText: s.isHi ? 'प्रोडक्ट का नाम *' : 'Product Name *',
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _catCtrl,
                    decoration: InputDecoration(
                      labelText: s.isHi ? 'कैटेगरी' : 'Category',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _unitCtrl,
                    decoration: InputDecoration(
                      labelText: s.isHi ? 'यूनिट (pcs/kg)' : 'Unit (pcs/kg)',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _packUnitCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Pack/Box Unit (Optional)',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _packSizeCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Units per Pack',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _skuCtrl,
                    decoration: const InputDecoration(labelText: 'SKU'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _barcodeCtrl,
                    decoration: InputDecoration(
                      labelText: 'Barcode',
                      suffixIcon: IconButton(
                        icon: const Icon(Icons.qr_code_scanner),
                        onPressed: () async {
                          final code = await context.push<String>(
                            '/scanner?pick=1',
                          );
                          if (code != null)
                            setState(() => _barcodeCtrl.text = code);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _sellCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: s.isHi ? 'बिक्री मूल्य *' : 'Selling Price *',
                    ),
                    validator: (v) => double.tryParse(v ?? '') == null
                        ? 'Enter valid price'
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _costCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: s.isHi ? 'खरीद मूल्य (Cost)' : 'Cost Price',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _mrpCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'MRP'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _hsnCtrl,
                    decoration: const InputDecoration(
                      labelText: 'HSN / SAC Code',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Wholesale Price Tiers UI
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  s.isHi
                      ? 'थोक मूल्य स्तर (Wholesale Tiers)'
                      : 'Wholesale Price Tiers',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                TextButton.icon(
                  onPressed: _showAddTierDialog,
                  icon: const Icon(Icons.add, size: 18),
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
                        '${_tiers[i].minQty.toStringAsFixed(0)}+ -> ${_tiers[i].unitPrice.toStringAsFixed(2)}',
                      ),
                      onDeleted: () => setState(() => _tiers.removeAt(i)),
                    ),
                ],
              ),
            const SizedBox(height: 14),

            Text(
              s.isHi ? 'GST / टैक्स दर' : 'GST / Tax Slab',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              children: [
                for (final rate in [0.0, 5.0, 12.0, 18.0, 28.0])
                  ChoiceChip(
                    label: Text('${rate.toStringAsFixed(0)}%'),
                    selected: _taxRate == rate,
                    onSelected: (_) => setState(() => _taxRate = rate),
                  ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.isHi
                    ? 'मूल्य में टैक्स शामिल है (Tax Inclusive)'
                    : 'Price includes tax (Inclusive)',
              ),
              value: _taxInclusive,
              onChanged: (v) => setState(() => _taxInclusive = v),
            ),
            const Divider(),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _stockCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: s.isHi
                          ? 'मौजूदा स्टॉक'
                          : 'Opening / Current Stock',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _lowAlertCtrl,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: s.isHi ? 'कम स्टॉक अलर्ट' : 'Low Stock Alert',
                    ),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                s.isHi ? 'बैच व एक्सपायरी ट्रैक करें' : 'Track Batch & Expiry',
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
                      ? 'Select Expiry Date'
                      : 'Expiry: $_expiryDate',
                ),
                trailing: TextButton(
                  onPressed: _pickExpiryDate,
                  child: const Text('Pick Date'),
                ),
              ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save),
              label: Text(s.isHi ? 'प्रोडक्ट सेव करें' : 'Save Product'),
            ),
          ],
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
      unit: _unitCtrl.text.trim().isEmpty ? 'pcs' : _unitCtrl.text.trim(),
      packUnit: _packUnitCtrl.text.trim(),
      packSize: double.tryParse(_packSizeCtrl.text) ?? 1.0,
      costPrice: double.tryParse(_costCtrl.text) ?? 0,
      sellPrice: double.tryParse(_sellCtrl.text) ?? 0,
      mrp: double.tryParse(_mrpCtrl.text) ?? 0,
      taxRate: _taxRate,
      taxInclusive: _taxInclusive,
      stockQty: double.tryParse(_stockCtrl.text) ?? 0,
      lowStockAlert: double.tryParse(_lowAlertCtrl.text) ?? 5,
      trackExpiry: _trackExpiry,
      expiryDate: _trackExpiry ? _expiryDate : '',
      priceTiers: _tiers,
    );
    await ref.read(productsProvider.notifier).saveProduct(item);
    if (mounted) Navigator.pop(context);
  }
}
