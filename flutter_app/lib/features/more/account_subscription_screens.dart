import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

Future<void> showAccountEditSheet(BuildContext context, WidgetRef ref) async {
  await context.push('/profile');
}

/// Complete Local Profile, Logo, GST, Address & Payment Details Editor.
class ProfileEditorScreen extends ConsumerStatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  ConsumerState<ProfileEditorScreen> createState() =>
      _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends ConsumerState<ProfileEditorScreen> {
  final _ownerCtrl = TextEditingController();
  final _shopCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _addrCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _bankHolderCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankAccCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();

  TaxMode _taxMode = TaxMode.indiaGst;
  String _currencyCode = 'INR';
  String _logoPath = '';
  String? _loadedKey;
  bool _saving = false;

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
    _shopCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _addrCtrl.dispose();
    _stateCtrl.dispose();
    _gstCtrl.dispose();
    _upiCtrl.dispose();
    _bankHolderCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankAccCtrl.dispose();
    _bankIfscCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickLogo(String bizId) async {
    final res = await FilePicker.platform.pickFiles(type: FileType.image);
    final srcPath = res?.files.single.path;
    if (srcPath == null || srcPath.isEmpty) return;
    final savedPath = await ref
        .read(khataDbProvider)
        .saveBusinessLogoFile(bizId, srcPath);
    if (!mounted) return;
    setState(() => _logoPath = savedPath);
  }

  Future<void> _saveAll(BusinessProfile biz) async {
    setState(() => _saving = true);
    try {
      final db = ref.read(khataDbProvider);
      final gst = _gstCtrl.text.trim().toUpperCase();
      if (gst.isNotEmpty && !db.native.validateGstin(gst) && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Note: GSTIN does not match standard 15-character format.',
            ),
          ),
        );
      }
      final cur = _currencies.firstWhere(
        (c) => c.code == _currencyCode,
        orElse: () => _currencies.first,
      );
      final owner = _ownerCtrl.text.trim();
      final shopName = _shopCtrl.text.trim().isEmpty
          ? biz.name
          : _shopCtrl.text.trim();
      final phone = _phoneCtrl.text.trim();
      final email = _emailCtrl.text.trim();

      final updatedBiz = biz.copyWith(
        name: shopName,
        ownerName: owner,
        phone: phone,
        email: email,
        address: _addrCtrl.text.trim(),
        stateCode: _stateCtrl.text.trim().isEmpty
            ? '27'
            : _stateCtrl.text.trim(),
        gstin: gst,
        taxMode: _taxMode,
        currencyCode: cur.code,
        currencySymbol: cur.symbol,
        upiId: _upiCtrl.text.trim(),
        logoPath: _logoPath,
        bankHolder: _bankHolderCtrl.text.trim(),
        bankName: _bankNameCtrl.text.trim(),
        bankAccountNo: _bankAccCtrl.text.trim(),
        bankIfsc: _bankIfscCtrl.text.trim().toUpperCase(),
        setupCompleted: true,
      );

      await ref.read(businessProvider.notifier).updateProfile(updatedBiz);
      await ref
          .read(accountProfileProvider.notifier)
          .save(
            AccountProfile(
              name: owner.isEmpty ? 'Account' : owner,
              email: email,
              phone: phone,
            ),
          );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile, logo & payment details saved!'),
          ),
        );
        Navigator.pop(context);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bizAsync = ref.watch(businessProvider);
    final account = ref.watch(accountProfileProvider).valueOrNull;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'प्रोफ़ाइल व दुकान विवरण' : 'Profile & Shop Details',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/businesses'),
            icon: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(s.isHi ? 'दुकान बदलें' : 'Switch'),
          ),
        ],
      ),
      body: bizAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (biz) {
          final key = '${biz.id}:${account?.name ?? ''}';
          if (_loadedKey != key) {
            _loadedKey = key;
            _ownerCtrl.text = biz.ownerName.isNotEmpty
                ? biz.ownerName
                : (account?.name != 'Account' ? (account?.name ?? '') : '');
            _shopCtrl.text = biz.name;
            _phoneCtrl.text = biz.phone.isNotEmpty
                ? biz.phone
                : (account?.phone ?? '');
            _emailCtrl.text = biz.email.isNotEmpty
                ? biz.email
                : (account?.email ?? '');
            _addrCtrl.text = biz.address;
            _stateCtrl.text = biz.stateCode;
            _gstCtrl.text = biz.gstin;
            _upiCtrl.text = biz.upiId;
            _bankHolderCtrl.text = biz.bankHolder;
            _bankNameCtrl.text = biz.bankName;
            _bankAccCtrl.text = biz.bankAccountNo;
            _bankIfscCtrl.text = biz.bankIfsc;
            _taxMode = biz.taxMode;
            _currencyCode = _currencies.any((c) => c.code == biz.currencyCode)
                ? biz.currencyCode
                : 'INR';
            _logoPath = biz.logoPath;
          }

          final hasLogoFile =
              _logoPath.isNotEmpty && File(_logoPath).existsSync();

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
            children: [
              // 1. Logo Picker Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          color: KhataColors.softIndigo(isDark),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: KhataColors.brandIndigo.withOpacity(0.3),
                            width: 1.5,
                          ),
                        ),
                        child: hasLogoFile
                            ? Image.file(File(_logoPath), fit: BoxFit.cover)
                            : const Icon(
                                Icons.storefront_rounded,
                                size: 32,
                                color: KhataColors.brandIndigo,
                              ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi ? 'दुकान का लोगो (Logo)' : 'Business Logo',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              s.isHi
                                  ? 'यह लोगो आपकी प्रोफ़ाइल और हर इनवॉइस पर दिखेगा।'
                                  : 'Shown on your profile, receipts & A4/A5 PDF invoices.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              children: [
                                FilledButton.tonalIcon(
                                  onPressed: () => _pickLogo(biz.id),
                                  icon: const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    size: 17,
                                  ),
                                  label: Text(
                                    hasLogoFile
                                        ? (s.isHi ? 'बदलें' : 'Change Logo')
                                        : (s.isHi
                                              ? 'लोगो चुनें'
                                              : 'Upload Logo'),
                                  ),
                                ),
                                if (hasLogoFile)
                                  TextButton.icon(
                                    onPressed: () =>
                                        setState(() => _logoPath = ''),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      size: 17,
                                      color: KhataColors.danger,
                                    ),
                                    label: Text(
                                      s.isHi ? 'हटाएँ' : 'Remove',
                                      style: const TextStyle(
                                        color: KhataColors.danger,
                                      ),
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
              ),
              const SizedBox(height: 16),

              // 2. Owner & Shop Identity
              Text(
                s.isHi
                    ? 'मालिक व दुकान की जानकारी'
                    : 'Owner & Business Details',
                style: const TextStyle(
                  fontSize: 15.5,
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
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _shopCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'दुकान / व्यापार का नाम *'
                      : 'Shop / Business Name *',
                  prefixIcon: const Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: s.isHi ? 'फ़ोन नंबर' : 'Phone',
                        prefixIcon: const Icon(Icons.phone_outlined),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: s.isHi ? 'ईमेल' : 'Email',
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _addrCtrl,
                maxLines: 2,
                decoration: InputDecoration(
                  labelText: s.isHi ? 'दुकान का पूरा पता' : 'Shop Address',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 16),

              // 3. Tax & GST Section
              Text(
                s.isHi ? 'टैक्स, GST व मुद्रा' : 'Tax, GST & Currency',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: DropdownButtonFormField<TaxMode>(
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
                        DropdownMenuItem(
                          value: TaxMode.none,
                          child: Text('No Tax'),
                        ),
                      ],
                      onChanged: (v) =>
                          setState(() => _taxMode = v ?? TaxMode.indiaGst),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _stateCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'State Code',
                        hintText: '27',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _gstCtrl,
                textCapitalization: TextCapitalization.characters,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'GST नंबर / VAT ID'
                      : 'GSTIN / VAT Number',
                  hintText: '27AAAAA0000A1Z5',
                  prefixIcon: const Icon(Icons.receipt_long_outlined),
                ),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: _currencyCode,
                decoration: const InputDecoration(
                  labelText: 'Currency',
                  prefixIcon: Icon(Icons.currency_rupee_rounded),
                ),
                items: [
                  for (final c in _currencies)
                    DropdownMenuItem(value: c.code, child: Text(c.label)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _currencyCode = v);
                },
              ),
              const SizedBox(height: 16),

              // 4. Payment & Bank Details Section
              Text(
                s.isHi
                    ? 'पेमेंट व बैंक विवरण (बिल / QR Pay के लिए)'
                    : 'Payment & Bank Details (Invoices & UPI QR)',
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _upiCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'UPI ID (QR कोड के लिए)'
                      : 'UPI ID (for Invoice & Standee QR)',
                  hintText: 'myshop@upi',
                  prefixIcon: const Icon(Icons.qr_code_2_rounded),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bankHolderCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'खाताधारक का नाम'
                      : 'Bank Account Holder Name',
                  prefixIcon: const Icon(Icons.account_box_outlined),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bankNameCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi ? 'बैंक का नाम' : 'Bank Name',
                  hintText: 'HDFC Bank / SBI',
                  prefixIcon: const Icon(Icons.account_balance_outlined),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: _bankAccCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: s.isHi ? 'अकाउंट नंबर' : 'Account Number',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _bankIfscCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'IFSC Code'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: bizAsync.valueOrNull == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _saving
                      ? null
                      : () => _saveAll(bizAsync.valueOrNull!),
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    _saving
                        ? (s.isHi ? 'सेव हो रहा है...' : 'Saving...')
                        : (s.isHi
                              ? 'प्रोफ़ाइल व पेमेंट सेव करें'
                              : 'Save Profile & Payment Details'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
    );
  }
}

Future<void> showRateAppSheet(BuildContext context, WidgetRef ref) async {
  final s = ref.read(stringsProvider);
  final db = ref.read(khataDbProvider);
  final raw = await db.getKv('app_feedback_json');
  int rating = 5;
  String savedComment = '';
  if (raw != null && raw.isNotEmpty) {
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      rating = (m['rating'] as num?)?.toInt() ?? 5;
      savedComment = (m['comment'] as String?) ?? '';
    } catch (_) {}
  }

  if (!context.mounted) return;
  final commentCtrl = TextEditingController(text: savedComment);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          4,
          18,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4D6),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.star_rounded,
                    color: Color(0xFFE5A024),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    s.isHi ? '${s.appName} को रेट करें' : 'Rate ${s.appName}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (int i = 1; i <= 5; i++)
                  IconButton(
                    iconSize: 36,
                    onPressed: () => setModalState(() => rating = i),
                    icon: Icon(
                      i <= rating
                          ? Icons.star_rounded
                          : Icons.star_outline_rounded,
                      color: i <= rating
                          ? const Color(0xFFE5A024)
                          : KhataColors.mutedSlate,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: commentCtrl,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: s.isHi
                    ? 'आपकी राय या सुझाव (वैकल्पिक)'
                    : 'Your feedback or feature note (Optional)',
              ),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                await db.setKv(
                  'app_feedback_json',
                  jsonEncode({
                    'rating': rating,
                    'comment': commentCtrl.text.trim(),
                    'submittedAt': DateTime.now().millisecondsSinceEpoch,
                  }),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        s.isHi
                            ? 'धन्यवाद! आपकी रेटिंग ($rating/5) सेव हो गई।'
                            : 'Thank you! Saved your $rating★ feedback.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.check),
              label: Text(s.isHi ? 'सबमिट करें' : 'Save Feedback'),
            ),
          ],
        ),
      ),
    ),
  );
}
