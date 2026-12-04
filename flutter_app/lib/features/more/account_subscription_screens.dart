import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

Future<void> showAccountEditSheet(BuildContext context, WidgetRef ref) async {
  await context.push('/profile');
}

/// Khazana-style `< Business profile` Editor (100% Free & Offline).
class ProfileEditorScreen extends ConsumerStatefulWidget {
  const ProfileEditorScreen({super.key});

  @override
  ConsumerState<ProfileEditorScreen> createState() =>
      _ProfileEditorScreenState();
}

class _ProfileEditorScreenState extends ConsumerState<ProfileEditorScreen> {
  final _ownerCtrl = TextEditingController();
  final _shopCtrl = TextEditingController();
  final _streetCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _bankHolderCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _bankAccCtrl = TextEditingController();
  final _bankIfscCtrl = TextEditingController();

  TaxMode _taxMode = TaxMode.indiaGst;
  String _currencyCode = 'INR';
  String _logoPath = '';
  String _mapPinLabel = '';
  String? _loadedKey;
  bool _saving = false;
  bool _showExtraBanking = false;

  static const _currencies = [
    (code: 'INR', symbol: '₹', label: 'Indian Rupee  INR'),
    (code: 'AED', symbol: 'د.إ', label: 'UAE Dirham  AED'),
    (code: 'SAR', symbol: 'ر.س', label: 'Saudi Riyal  SAR'),
    (code: 'USD', symbol: '\$', label: 'US Dollar  USD'),
    (code: 'EUR', symbol: '€', label: 'Euro  EUR'),
    (code: 'GBP', symbol: '£', label: 'UK Pound  GBP'),
  ];

  @override
  void dispose() {
    _ownerCtrl.dispose();
    _shopCtrl.dispose();
    _streetCtrl.dispose();
    _cityCtrl.dispose();
    _pinCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _gstCtrl.dispose();
    _panCtrl.dispose();
    _stateCtrl.dispose();
    _upiCtrl.dispose();
    _bankHolderCtrl.dispose();
    _bankNameCtrl.dispose();
    _bankAccCtrl.dispose();
    _bankIfscCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadExtraKv(BusinessProfile biz) async {
    final db = ref.read(khataDbProvider);
    final raw = await db.getKv('shop_profile_extra_${biz.id}');
    if (raw != null && raw.isNotEmpty && mounted) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        setState(() {
          if (_cityCtrl.text.isEmpty) {
            _cityCtrl.text = (m['city'] as String?) ?? '';
          }
          if (_pinCtrl.text.isEmpty) {
            _pinCtrl.text = (m['pin'] as String?) ?? '';
          }
          if (_panCtrl.text.isEmpty) {
            _panCtrl.text = (m['pan'] as String?) ?? '';
          }
          _mapPinLabel = (m['mapPin'] as String?) ?? '';
        });
      } catch (_) {}
    }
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

  Future<void> _showMapPinDialog(BusinessProfile biz) async {
    final pinCtrl = TextEditingController(
      text: _mapPinLabel.isNotEmpty
          ? _mapPinLabel
          : [
              _streetCtrl.text.trim(),
              _cityCtrl.text.trim(),
              _pinCtrl.text.trim(),
            ].where((e) => e.isNotEmpty).join(', '),
    );
    final res = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Pin shop location'),
        content: TextField(
          controller: pinCtrl,
          maxLines: 2,
          decoration: const InputDecoration(
            labelText: 'Shop locality or GPS coordinates',
            hintText: 'e.g. Connaught Place, New Delhi or 28.6315, 77.2167',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, pinCtrl.text.trim()),
            child: const Text('Save Pin'),
          ),
        ],
      ),
    );
    pinCtrl.dispose();
    if (res != null) {
      setState(() => _mapPinLabel = res);
    }
  }

  Future<void> _pickBusinessNiche(
    BuildContext context,
    String bizId,
    String currentNicheId,
    bool isHi,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, ctrl) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  isHi ? 'व्यापार चुनें' : 'Select business category',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
            Expanded(
              child: GridView.builder(
                controller: ctrl,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.1,
                ),
                itemCount: businessNiches.length,
                itemBuilder: (_, idx) {
                  final n = businessNiches[idx];
                  final selected = n.id == currentNicheId;
                  return InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () async {
                      await ref
                          .read(khataDbProvider)
                          .setKv('business_niche_$bizId', n.id);
                      ref.invalidate(businessNicheProvider);
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(
                        color: selected
                            ? KhataColors.brandIndigo.withOpacity(0.12)
                            : Theme.of(context).cardTheme.color,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: selected
                              ? KhataColors.brandIndigo
                              : Theme.of(context).dividerColor.withOpacity(0.2),
                          width: selected ? 1.8 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            n.icon,
                            size: 18,
                            color: KhataColors.brandIndigo,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              n.label(isHi),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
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
      ),
    );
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
      final combinedAddress = [
        _streetCtrl.text.trim(),
        _cityCtrl.text.trim(),
        _pinCtrl.text.trim(),
      ].where((e) => e.isNotEmpty).join(', ');

      await db.setKv(
        'shop_profile_extra_${biz.id}',
        jsonEncode({
          'city': _cityCtrl.text.trim(),
          'pin': _pinCtrl.text.trim(),
          'pan': _panCtrl.text.trim().toUpperCase(),
          'mapPin': _mapPinLabel,
        }),
      );

      final updatedBiz = biz.copyWith(
        name: shopName,
        ownerName: owner,
        phone: phone,
        email: email,
        address: combinedAddress,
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
          const SnackBar(content: Text('Business profile saved!')),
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
    final nicheId = ref.watch(businessNicheProvider).valueOrNull ?? 'grocery';
    final nicheInfo = findBusinessNiche(nicheId);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? KhataColors.darkBg : const Color(0xFFF5F6FA);

    return Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Text(
          s.isHi ? 'बिज़नेस प्रोफ़ाइल' : 'Business profile',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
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
            _streetCtrl.text = biz.address;
            _phoneCtrl.text = biz.phone.isNotEmpty
                ? biz.phone
                : (account?.phone ?? '');
            _emailCtrl.text = biz.email.isNotEmpty
                ? biz.email
                : (account?.email ?? '');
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
            _loadExtraKv(biz);
          }

          final hasLogoFile =
              _logoPath.isNotEmpty && File(_logoPath).existsSync();
          final selectedCur = _currencies.firstWhere(
            (c) => c.code == _currencyCode,
            orElse: () => _currencies.first,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
            children: [
              // 1. OpenStreetMap Location Pin Banner (Matches Image 1)
              Container(
                height: 152,
                decoration: BoxDecoration(
                  color: isDark
                      ? KhataColors.darkCard
                      : const Color(0xFFE9EBEF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? KhataColors.darkBorder
                        : const Color(0xFFE2E5EF),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _SubtleMapGridPainter(isDark: isDark),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.88),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '© OpenStreetMap',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF4B5563),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                        decoration: BoxDecoration(
                          color: isDark ? KhataColors.darkBg : Colors.white,
                          borderRadius: BorderRadius.circular(28),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.location_on_outlined,
                              color: KhataColors.brandIndigo,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _mapPinLabel.isNotEmpty
                                    ? _mapPinLabel
                                    : (s.isHi
                                          ? 'दुकान का लोकेशन पिन करें'
                                          : 'Put your shop on the map'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            InkWell(
                              onTap: () => _showMapPinDialog(biz),
                              borderRadius: BorderRadius.circular(20),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: KhataColors.brandIndigo,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Pin it',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    SizedBox(width: 2),
                                    Icon(
                                      Icons.chevron_right_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Shop Logo + Name + Street + City + PIN Card
              _ProfileGroupCard(
                isDark: isDark,
                child: Column(
                  children: [
                    Row(
                      children: [
                        InkWell(
                          onTap: () => _pickLogo(biz.id),
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            width: 56,
                            height: 56,
                            clipBehavior: Clip.antiAlias,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.white.withOpacity(0.08)
                                  : const Color(0xFFECEEF6),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: hasLogoFile
                                ? Image.file(File(_logoPath), fit: BoxFit.cover)
                                : const Icon(
                                    Icons.add_photo_alternate_outlined,
                                    color: Color(0xFF7B8296),
                                    size: 24,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: InkWell(
                            onTap: () => _pickLogo(biz.id),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Shop logo',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  hasLogoFile ? 'Tap to change or remove logo' : 'Tap to add — printed at the top of your bills.',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? KhataColors.mutedSlate
                                        : const Color(0xFF6E758A),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (hasLogoFile)
                          IconButton(
                            onPressed: () => setState(() => _logoPath = ''),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: KhataColors.danger,
                              size: 20,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _CleanBoxField(
                      controller: _shopCtrl,
                      icon: Icons.storefront_outlined,
                      hint: 'Shop name',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _CleanBoxField(
                      controller: _streetCtrl,
                      icon: Icons.location_on_outlined,
                      hint: 'Shop no., street, area',
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 6,
                          child: _CleanBoxField(
                            controller: _cityCtrl,
                            icon: Icons.location_city_outlined,
                            hint: 'City',
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 4,
                          child: _CleanBoxField(
                            controller: _pinCtrl,
                            hint: 'PIN code',
                            keyboardType: TextInputType.number,
                            isDark: isDark,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 3. Business Niche Selector Card
              _ProfileGroupCard(
                isDark: isDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: InkWell(
                  onTap: () =>
                      _pickBusinessNiche(context, biz.id, nicheId, s.isHi),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: KhataColors.softIndigo(isDark),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              nicheInfo.icon,
                              size: 16,
                              color: KhataColors.brandIndigo,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              nicheInfo.label(s.isHi),
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: KhataColors.brandIndigo,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF9CA3B8),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 4. Phone & Email Card
              _ProfileGroupCard(
                isDark: isDark,
                child: Column(
                  children: [
                    _CleanBoxField(
                      controller: _phoneCtrl,
                      icon: Icons.phone_outlined,
                      hint: 'Phone',
                      keyboardType: TextInputType.phone,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _CleanBoxField(
                      controller: _emailCtrl,
                      icon: Icons.email_outlined,
                      hint: 'Email',
                      keyboardType: TextInputType.emailAddress,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 5. GSTIN & Shop's PAN Card
              _ProfileGroupCard(
                isDark: isDark,
                child: Column(
                  children: [
                    _CleanBoxField(
                      controller: _gstCtrl,
                      icon: Icons.account_balance_outlined,
                      hint: 'GSTIN / Tax ID',
                      caps: TextCapitalization.characters,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 8),
                    _CleanBoxField(
                      controller: _panCtrl,
                      icon: Icons.badge_outlined,
                      hint: "Shop's PAN",
                      caps: TextCapitalization.characters,
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 6. Currency Card
              _ProfileGroupCard(
                isDark: isDark,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 4,
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedCur.code,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    items: [
                      for (final c in _currencies)
                        DropdownMenuItem(
                          value: c.code,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 13,
                                backgroundColor: KhataColors.softIndigo(isDark),
                                child: Text(
                                  c.symbol,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: KhataColors.brandIndigo,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Text(
                                c.label,
                                style: const TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) setState(() => _currencyCode = v);
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 7. Collapsible Owner, UPI & Bank Details (for Invoices)
              _ProfileGroupCard(
                isDark: isDark,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    ListTile(
                      onTap: () => setState(
                        () => _showExtraBanking = !_showExtraBanking,
                      ),
                      leading: CircleAvatar(
                        radius: 16,
                        backgroundColor: KhataColors.softIndigo(isDark),
                        child: const Icon(
                          Icons.account_balance_wallet_outlined,
                          size: 17,
                          color: KhataColors.brandIndigo,
                        ),
                      ),
                      title: const Text(
                        'Owner Name, UPI ID & Bank Details',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: Icon(
                        _showExtraBanking
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                      ),
                    ),
                    if (_showExtraBanking)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                        child: Column(
                          children: [
                            _CleanBoxField(
                              controller: _ownerCtrl,
                              icon: Icons.person_outline_rounded,
                              hint: 'Owner Name',
                              isDark: isDark,
                            ),
                            const SizedBox(height: 8),
                            _CleanBoxField(
                              controller: _upiCtrl,
                              icon: Icons.qr_code_2_rounded,
                              hint: 'UPI ID (e.g. myshop@upi)',
                              isDark: isDark,
                            ),
                            const SizedBox(height: 8),
                            _CleanBoxField(
                              controller: _bankHolderCtrl,
                              icon: Icons.account_box_outlined,
                              hint: 'Bank Account Holder Name',
                              isDark: isDark,
                            ),
                            const SizedBox(height: 8),
                            _CleanBoxField(
                              controller: _bankNameCtrl,
                              icon: Icons.account_balance_outlined,
                              hint: 'Bank Name (e.g. HDFC / SBI)',
                              isDark: isDark,
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _CleanBoxField(
                                    controller: _bankAccCtrl,
                                    hint: 'Account No',
                                    keyboardType: TextInputType.number,
                                    isDark: isDark,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  flex: 2,
                                  child: _CleanBoxField(
                                    controller: _bankIfscCtrl,
                                    hint: 'IFSC Code',
                                    caps: TextCapitalization.characters,
                                    isDark: isDark,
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
            ],
          );
        },
      ),
      bottomNavigationBar: bizAsync.valueOrNull == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                    minimumSize: const Size.fromHeight(50),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: _saving
                      ? null
                      : () => _saveAll(bizAsync.valueOrNull!),
                  child: Text(
                    _saving
                        ? (s.isHi ? 'सेव हो रहा है...' : 'Saving...')
                        : (s.isHi ? 'बदलाव सेव करें' : 'Save changes'),
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}

class _ProfileGroupCard extends StatelessWidget {
  final bool isDark;
  final EdgeInsetsGeometry padding;
  final Widget child;

  const _ProfileGroupCard({
    required this.isDark,
    this.padding = const EdgeInsets.all(14),
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: isDark ? KhataColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? KhataColors.darkBorder : const Color(0xFFE9ECF4),
        ),
      ),
      child: child,
    );
  }
}

class _CleanBoxField extends StatelessWidget {
  final TextEditingController controller;
  final IconData? icon;
  final String hint;
  final TextInputType? keyboardType;
  final TextCapitalization caps;
  final bool isDark;

  const _CleanBoxField({
    required this.controller,
    this.icon,
    required this.hint,
    this.keyboardType,
    this.caps = TextCapitalization.none,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      textCapitalization: caps,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: icon == null ? null : Icon(icon, size: 19),
        isDense: true,
        filled: true,
        fillColor: isDark
            ? Colors.white.withOpacity(0.04)
            : const Color(0xFFFAFBFD),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? KhataColors.darkBorder : const Color(0xFFE6E9F2),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: isDark ? KhataColors.darkBorder : const Color(0xFFE6E9F2),
          ),
        ),
      ),
    );
  }
}

class _SubtleMapGridPainter extends CustomPainter {
  final bool isDark;
  _SubtleMapGridPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final road = Paint()
      ..color = isDark
          ? Colors.white.withOpacity(0.06)
          : Colors.white.withOpacity(0.75)
      ..strokeWidth = 3;
    final sub = Paint()
      ..color = isDark
          ? Colors.white.withOpacity(0.03)
          : Colors.white.withOpacity(0.45)
      ..strokeWidth = 1.4;
    for (double y = 24; y < size.height; y += 34) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y - 10), sub);
    }
    for (double x = 30; x < size.width; x += 58) {
      canvas.drawLine(Offset(x, 0), Offset(x + 16, size.height), sub);
    }
    canvas.drawLine(
      Offset(0, size.height * 0.45),
      Offset(size.width, size.height * 0.25),
      road,
    );
    canvas.drawLine(
      Offset(size.width * 0.35, 0),
      Offset(size.width * 0.55, size.height),
      road,
    );
    canvas.drawCircle(
      Offset(size.width * 0.46, size.height * 0.36),
      6,
      Paint()..color = KhataColors.brandIndigo.withOpacity(0.25),
    );
    canvas.drawCircle(
      Offset(size.width * 0.46, size.height * 0.36),
      3,
      Paint()..color = KhataColors.brandIndigo,
    );
  }

  @override
  bool shouldRepaint(covariant _SubtleMapGridPainter old) =>
      old.isDark != isDark;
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
