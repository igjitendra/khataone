import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/state/app_providers.dart';

/// Offline CSV Product Catalog Import & Export Screen.
class CsvImportScreen extends ConsumerStatefulWidget {
  const CsvImportScreen({super.key});

  @override
  ConsumerState<CsvImportScreen> createState() => _CsvImportScreenState();
}

class _CsvImportScreenState extends ConsumerState<CsvImportScreen> {
  final _csvCtrl = TextEditingController(
    text:
        'name,category,sku,barcode,hsn,unit,cost_price,sell_price,tax_rate,stock_qty\n'
        'Sugar 1kg,Grocery,SUG-1K,8901001009991,1701,kg,38,45,5,50\n'
        'Cooking Oil 1L,Grocery,OIL-1L,8901001009992,1512,ltr,118,140,5,30',
  );
  bool _importing = false;

  @override
  void dispose() {
    _csvCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'CSV इम्पोर्ट व एक्सपोर्ट' : 'CSV Import & Export',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            s.isHi
                ? 'कॉलम क्रम: name, category, sku, barcode, hsn, unit, cost_price, sell_price, tax_rate, stock_qty'
                : 'Columns: name, category, sku, barcode, hsn, unit, cost_price, sell_price, tax_rate, stock_qty',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _pickCsvFile,
                  icon: const Icon(Icons.upload_file),
                  label: Text(s.isHi ? 'CSV फ़ाइल चुनें' : 'Pick .CSV File'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _exportCsv,
                  icon: const Icon(Icons.download),
                  label: Text(s.isHi ? 'कैटलॉग एक्सपोर्ट' : 'Export CSV'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _csvCtrl,
            maxLines: 10,
            decoration: const InputDecoration(
              labelText: 'CSV Data Preview / Paste',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: _importing ? null : _runImport,
            icon: const Icon(Icons.playlist_add_check),
            label: Text(
              _importing
                  ? 'Importing...'
                  : (s.isHi
                        ? 'प्रोडक्ट्स इम्पोर्ट करें'
                        : 'Import Products Now'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickCsvFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['csv', 'txt'],
    );
    final path = res?.files.single.path;
    if (path == null) return;
    final content = await File(path).readAsString();
    setState(() => _csvCtrl.text = content);
  }

  Future<void> _runImport() async {
    setState(() => _importing = true);
    try {
      final biz = await ref.read(businessProvider.future);
      final count = await ref
          .read(khataDbProvider)
          .importProductsCsv(biz.id, _csvCtrl.text);
      ref.invalidate(productsProvider);
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Imported $count product(s)!')));
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _exportCsv() async {
    final biz = await ref.read(businessProvider.future);
    final path = await ref.read(khataDbProvider).exportProductsCsv(biz.id);
    await Share.shareXFiles([XFile(path)], text: 'KhataOne Products CSV');
  }
}
