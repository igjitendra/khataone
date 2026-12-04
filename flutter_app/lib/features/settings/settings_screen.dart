import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _ownerCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankAccCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();
  TaxMode _taxMode = TaxMode.indiaGst;
  String _currencyCode = 'INR';
  String _logoPath = '';
  String? _loadedSig;

  static const _currencies = [
    (code: 'INR', symbol: '₹', label: 'INR (₹) — India'),
    (code: 'AED', symbol: 'د.إ', label: 'AED (د.إ) — UAE'),
    (code: 'SAR', symbol: 'ر.س', label: 'SAR (ر.س) — Saudi Arabia'),
    (code: 'USD', symbol: '\$', label: 'USD (\$) — US Dollar'),
    (code: 'EUR', symbol: '€', label: 'EUR (€) — Euro'),
    (code: 'GBP', symbol: '£', label: 'GBP (£) — UK Pound'),
  ];

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addrCtrl.dispose();
    _gstCtrl.dispose();
    _upiCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankAccCtrl.dispose();
    _bankIfscCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final currentLang = ref.watch(localeProvider);
    final bizAsync = ref.watch(businessProvider);
    final db = ref.watch(khataDbProvider);

    return Scaffold(
      appBar: AppBar(title: Text(s.settings)),
      body: bizAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (biz) {
          final sig =
              '${biz.id}:${biz.name}:${biz.ownerName}:${biz.logoPath}:${biz.upiId}:${biz.gstin}:${biz.bankAccountNo}';
          if (_loadedSig != sig) {
            _loadedSig = sig;
            _ownerCtrl.text = biz.ownerName;
            _nameCtrl.text = biz.name;
            _phoneCtrl.text = biz.phone;
            _emailCtrl.text = biz.email;
            _addrCtrl.text = biz.address;
            _gstCtrl.text = biz.gstin;
            _upiCtrl.text = biz.upiId;
            _bankNameCtrl.text = biz.bankName;
            _bankAccCtrl.text = biz.bankAccountNo;
            _bankIfscCtrl.text = biz.bankIfsc;
            _logoPath = biz.logoPath;
            _taxMode = biz.taxMode;
            _currencyCode = _currencies.any((c) => c.code == biz.currencyCode)
                ? biz.currencyCode
                : 'INR';
          }

          final hasLogo = _logoPath.isNotEmpty && File(_logoPath).existsSync();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  onTap: () => context.push('/profile'),
                  leading: CircleAvatar(
                    backgroundColor: const Color(0xFFECEEFA),
                    backgroundImage: hasLogo
                        ? FileImage(File(_logoPath))
                        : null,
                    child: hasLogo
                        ? null
                        : const Icon(Icons.storefront_rounded),
                  ),
                  title: Text(
                    s.isHi
                        ? 'प्रोफ़ाइल, लोगो व पेमेंट विवरण'
                        : 'Profile, Logo & Payment Details',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    s.isHi
                        ? 'ऑनर नेम, लोगो, GST, पता और बैंक/UPI यहीं से बदलें'
                        : 'Owner name, logo, GSTIN, address, UPI & bank details',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 12),
              // Language Picker
              DropdownButtonFormField<String>(
                value: currentLang,
                decoration: const InputDecoration(
                  labelText: 'Language / भाषा',
                  prefixIcon: Icon(Icons.translate),
                ),
                items: [
                  for (final l in AppStrings.supportedLanguages)
                    DropdownMenuItem(value: l.code, child: Text(l.label)),
                ],
                onChanged: (v) {
                  if (v != null) setAppLocale(ref, v);
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tileColor: Theme.of(context).cardTheme.color,
                leading: const Icon(Icons.playlist_add_check_rounded),
                title: Text(
                  s.isHi
                      ? 'बिज़नेस कैटेगरी व तैयार लिस्ट'
                      : 'Business Niche & Ready Product List',
                ),
                subtitle: Text(
                  s.isHi
                      ? 'दुकान की कैटेगरी बदलें या तैयार प्रोडक्ट्स जोड़ें'
                      : 'Pick items from 23 business niche templates',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/ready-list'),
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tileColor: Theme.of(context).cardTheme.color,
                leading: const Icon(Icons.palette_outlined),
                title: Text(
                  s.isHi
                      ? 'इनवॉइस टेम्पलेट्स व डिज़ाइन (30 थीम)'
                      : 'Invoice Templates & Receipt Looks',
                ),
                subtitle: Text(
                  s.isHi
                      ? 'A4, Tally, Banner, 80mm/58mm थर्मल और 30 थीम'
                      : '7 layouts (A4 + 58mm/80mm) & 30 Khazana looks',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/invoice-templates'),
              ),
              const SizedBox(height: 8),
              ListTile(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                tileColor: Theme.of(context).cardTheme.color,
                leading: const Icon(Icons.auto_fix_high_outlined),
                title: Text(
                  s.isHi
                      ? 'दुकान सेटअप विज़ार्ड फिर चलाएँ'
                      : 'Re-run Onboarding Setup Wizard',
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/onboarding'),
              ),
              const SizedBox(height: 18),

              Text(
                s.isHi ? 'दुकान की जानकारी' : 'Business Profile',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _ownerCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'मालिक का नाम (Owner Name)'
                      : 'Owner Name',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Shop Name'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Phone'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addrCtrl,
                decoration: const InputDecoration(labelText: 'Address'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _currencyCode,
                decoration: const InputDecoration(labelText: 'Currency'),
                items: [
                  for (final c in _currencies)
                    DropdownMenuItem(value: c.code, child: Text(c.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _currencyCode = v);
                },
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<TaxMode>(
                value: _taxMode,
                decoration: const InputDecoration(labelText: 'Tax Mode'),
                items: const [
                  DropdownMenuItem(
                    value: TaxMode.indiaGst,
                    child: Text('India GST'),
                  ),
                  DropdownMenuItem(
                    value: TaxMode.uaeVat,
                    child: Text('UAE VAT'),
                  ),
                  DropdownMenuItem(
                    value: TaxMode.saudiZatca,
                    child: Text('Saudi ZATCA'),
                  ),
                  DropdownMenuItem(value: TaxMode.none, child: Text('No Tax')),
                ],
                onChanged: (v) =>
                    setState(() => _taxMode = v ?? TaxMode.indiaGst),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _gstCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(labelText: 'GSTIN / VAT ID'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _upiCtrl,
                decoration: const InputDecoration(
                  labelText: 'UPI ID (for QR Pay)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bankNameCtrl,
                decoration: const InputDecoration(labelText: 'Bank Name'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _bankAccCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Bank Account No',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _bankIfscCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'IFSC'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: () async {
                  final gst = _gstCtrl.text.trim().toUpperCase();
                  if (gst.isNotEmpty && !db.native.validateGstin(gst)) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Warning: GSTIN format does not match 15-char standard.',
                        ),
                      ),
                    );
                  }
                  final cur = _currencies.firstWhere(
                    (c) => c.code == _currencyCode,
                    orElse: () => _currencies.first,
                  );
                  final owner = _ownerCtrl.text.trim();
                  await ref
                      .read(businessProvider.notifier)
                      .updateProfile(
                        biz.copyWith(
                          name: _nameCtrl.text.trim(),
                          ownerName: owner,
                          phone: _phoneCtrl.text.trim(),
                          email: _emailCtrl.text.trim(),
                          address: _addrCtrl.text.trim(),
                          currencyCode: cur.code,
                          currencySymbol: cur.symbol,
                          gstin: gst,
                          taxMode: _taxMode,
                          upiId: _upiCtrl.text.trim(),
                          bankName: _bankNameCtrl.text.trim(),
                          bankAccountNo: _bankAccCtrl.text.trim(),
                          bankIfsc: _bankIfscCtrl.text.trim().toUpperCase(),
                          setupCompleted: true,
                        ),
                      );
                  await ref
                      .read(accountProfileProvider.notifier)
                      .save(
                        AccountProfile(
                          name: owner.isEmpty ? 'Account' : owner,
                          email: _emailCtrl.text.trim(),
                          phone: _phoneCtrl.text.trim(),
                        ),
                      );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Saved locally')),
                    );
                  }
                },
                icon: const Icon(Icons.save),
                label: Text(
                  s.isHi ? 'प्रोफाइल सेव करें' : 'Save Business Profile',
                ),
              ),

              const Divider(height: 32),
              Text(
                s.backupRestore,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final path = await db.exportBestAvailableBackup();
                  await Share.shareXFiles([
                    XFile(path),
                  ], text: 'KhataOne Offline Backup');
                },
                icon: const Icon(Icons.download),
                label: Text(
                  db.native.isLoaded
                      ? 'Export Zstd Backup (.khataone)'
                      : (s.isHi
                            ? 'ऑफ़लाइन बैकअप एक्सपोर्ट / शेयर करें'
                            : 'Export & Share Offline Backup'),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['json', 'khataone'],
                  );
                  final path = res?.files.single.path;
                  if (path == null) return;
                  if (path.endsWith('.khataone') && db.native.isLoaded) {
                    final dir = await getApplicationDocumentsDirectory();
                    final dbPath = p.join(dir.path, 'khataone.db');
                    db.native.restoreZstdBackup(path, dbPath);
                  } else {
                    final raw = await File(path).readAsString();
                    await db.restoreJsonBackup(raw);
                  }
                  ref.invalidate(businessProvider);
                  ref.invalidate(productsProvider);
                  ref.invalidate(partiesProvider);
                  ref.invalidate(invoicesProvider);
                  ref.invalidate(expensesProvider);
                  ref.invalidate(purchaseOrdersProvider);
                  ref.invalidate(offersProvider);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Backup restored locally!')),
                    );
                  }
                },
                icon: const Icon(Icons.restore),
                label: Text(
                  s.isHi
                      ? 'बैकअप फ़ाइल से रीस्टोर करें'
                      : 'Restore from .JSON / .khataone Backup',
                ),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.memory),
                title: const Text('Rust Native Core Engine (FFI)'),
                subtitle: Text(
                  db.native.isLoaded
                      ? 'Active (libkhataone_core loaded)'
                      : 'Fallback Mode (sqflite FFI)',
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
