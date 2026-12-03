import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class _CountryCurrencyPreset {
  final String code;
  final String flag;
  final String countryName;
  final String currencyName;
  final String currencyCode;
  final String symbol;
  final TaxMode taxMode;

  const _CountryCurrencyPreset({
    required this.code,
    required this.flag,
    required this.countryName,
    required this.currencyName,
    required this.currencyCode,
    required this.symbol,
    required this.taxMode,
  });
}

const List<_CountryCurrencyPreset> _countryPresets = [
  _CountryCurrencyPreset(
    code: 'IN',
    flag: '🇮🇳',
    countryName: 'India',
    currencyName: 'Indian Rupee',
    currencyCode: 'INR',
    symbol: '₹',
    taxMode: TaxMode.indiaGst,
  ),
  _CountryCurrencyPreset(
    code: 'AE',
    flag: '🇦🇪',
    countryName: 'United Arab Emirates',
    currencyName: 'UAE Dirham',
    currencyCode: 'AED',
    symbol: 'د.إ',
    taxMode: TaxMode.uaeVat,
  ),
  _CountryCurrencyPreset(
    code: 'SA',
    flag: '🇸🇦',
    countryName: 'Saudi Arabia',
    currencyName: 'Saudi Riyal',
    currencyCode: 'SAR',
    symbol: '﷼',
    taxMode: TaxMode.saudiZatca,
  ),
  _CountryCurrencyPreset(
    code: 'US',
    flag: '🇺🇸',
    countryName: 'United States / Global',
    currencyName: 'US Dollar',
    currencyCode: 'USD',
    symbol: r'$',
    taxMode: TaxMode.none,
  ),
  _CountryCurrencyPreset(
    code: 'OTHER',
    flag: '🌍',
    countryName: 'Other Country (No GST/VAT)',
    currencyName: 'Indian Rupee / Custom',
    currencyCode: 'INR',
    symbol: '₹',
    taxMode: TaxMode.none,
  ),
];

/// Guided zero-login onboarding inspired by Khazana:
/// Welcome -> What do you sell? -> Choose your language -> Where is your shop? -> Ready-list catalog.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step =
      0; // 0: Welcome, 1: Niche, 2: Language, 3: Country & Shop, 4: Tax/GST
  String? _selectedNiche;
  _CountryCurrencyPreset _country = _countryPresets.first;
  bool? _gstRegistered;
  late TextEditingController _shopNameCtrl;
  late TextEditingController _gstinCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final existing = ref.read(businessProvider).valueOrNull;
    _shopNameCtrl = TextEditingController(text: existing?.name ?? 'My Shop');
    _gstinCtrl = TextEditingController(text: existing?.gstin ?? '');
  }

  @override
  void dispose() {
    _shopNameCtrl.dispose();
    _gstinCtrl.dispose();
    super.dispose();
  }

  Future<void> _restoreFromWelcome() async {
    try {
      final res = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'khataone'],
      );
      final path = res?.files.single.path;
      if (path == null) return;

      setState(() => _saving = true);
      final db = ref.read(khataDbProvider);
      if (path.endsWith('.khataone') && db.native.isLoaded) {
        final dir = await getApplicationDocumentsDirectory();
        final dbPath = p.join(dir.path, 'khataone.db');
        db.native.restoreZstdBackup(path, dbPath);
      } else {
        final raw = await File(path).readAsString();
        await db.restoreJsonBackup(raw);
      }

      final active = await db.getActiveBusiness();
      if (!active.setupCompleted) {
        await db.updateBusiness(active.copyWith(setupCompleted: true));
      }

      ref.invalidate(businessProvider);
      ref.invalidate(businessNicheProvider);
      ref.invalidate(productsProvider);
      ref.invalidate(partiesProvider);
      ref.invalidate(invoicesProvider);
      ref.invalidate(expensesProvider);
      ref.invalidate(purchaseOrdersProvider);
      ref.invalidate(offersProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Backup restored locally!')));
      context.go('/home');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _skipOnboarding() async {
    setState(() => _saving = true);
    try {
      final biz = await ref.read(businessProvider.future);
      await ref
          .read(businessProvider.notifier)
          .updateProfile(biz.copyWith(setupCompleted: true));
      if (mounted) context.go('/home');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _finishToReadyCatalog() async {
    setState(() => _saving = true);
    try {
      final niche = _selectedNiche ?? 'grocery';
      final biz = await ref.read(businessProvider.future);
      final cleanName = _shopNameCtrl.text.trim();
      final isTaxReg = _gstRegistered == true;
      final resolvedTax = isTaxReg
          ? (_country.taxMode == TaxMode.none
                ? TaxMode.indiaGst
                : _country.taxMode)
          : TaxMode.none;
      final updated = biz.copyWith(
        name: cleanName.isEmpty ? 'My Shop' : cleanName,
        taxMode: resolvedTax,
        gstin: isTaxReg ? _gstinCtrl.text.trim().toUpperCase() : '',
        currencyCode: _country.currencyCode,
        currencySymbol: _country.symbol,
        setupCompleted: true,
      );
      await ref.read(businessProvider.notifier).updateProfile(updated);
      await ref.read(businessProvider.notifier).setNiche(niche);

      if (!mounted) return;
      context.go('/ready-list?niche=$niche&onboarding=1');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) {
          setState(() => _step--);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: switch (_step) {
              0 => _buildWelcome(context, s, isDark),
              1 => _buildNicheStep(context, s, isDark),
              2 => _buildLanguageStep(context, s, isDark),
              3 => _buildLocationStep(context, s, isDark),
              _ => _buildGstStep(context, s, isDark),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildWelcome(BuildContext context, AppStrings s, bool isDark) {
    final bgTint = isDark ? KhataColors.darkCard : const Color(0xFFEEEFFE);
    return Padding(
      key: const ValueKey('step-0'),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 24),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: _saving ? null : _skipOnboarding,
              child: Text(s.skipForNow),
            ),
          ),
          const Spacer(flex: 2),
          SizedBox(
            height: 210,
            width: 300,
            child: CustomPaint(
              painter: _ShopIllustrationPainter(isDark: isDark),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'KhataOne',
            style: TextStyle(
              fontSize: 34,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            s.isHi ? 'आपकी दुकान, आपकी जेब में।' : 'Your shop, in your pocket.',
            style: TextStyle(
              fontSize: 16,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              _FeatureBadge(
                icon: Icons.receipt_long_outlined,
                label: s.isHi ? 'बिलिंग' : 'Billing',
                bg: bgTint,
              ),
              _FeatureBadge(
                icon: Icons.inventory_2_outlined,
                label: s.isHi ? 'स्टॉक' : 'Stock',
                bg: bgTint,
              ),
              _FeatureBadge(
                icon: Icons.account_balance_wallet_outlined,
                label: s.isHi ? 'उधार खाता' : 'Dues',
                bg: bgTint,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            s.isHi
                ? '100% ऑफ़लाइन • बिना किसी लॉगिन के'
                : '100% Offline • Zero Login Required',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: KhataColors.emerald,
            ),
          ),
          const Spacer(flex: 3),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _saving ? null : () => setState(() => _step = 1),
              child: Text(s.isHi ? 'शुरू करें (Get started)' : 'Get started'),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 54,
            child: FilledButton.tonalIcon(
              style: FilledButton.styleFrom(
                backgroundColor: bgTint,
                foregroundColor: isDark
                    ? Colors.white
                    : KhataColors.brandIndigo,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: _saving ? null : _restoreFromWelcome,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cloud_download_outlined),
              label: Text(s.isHi ? 'बैकअप रीस्टोर करें' : 'Restore a backup'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNicheStep(BuildContext context, AppStrings s, bool isDark) {
    return Column(
      key: const ValueKey('step-1'),
      children: [
        _StepHeader(
          title: s.isHi ? 'आप क्या बेचते हैं?' : 'What do you sell?',
          onBack: () => setState(() => _step = 0),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              s.isHi
                  ? 'अपनी दुकान की कैटेगरी चुनें — हम आपके लिए तैयार प्रोडक्ट लिस्ट लाएँगे।'
                  : 'Pick your business type to get a ready-made product catalog list.',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: LayoutBuilder(
            builder: (_, constraints) {
              final cols = constraints.maxWidth >= 720 ? 3 : 2;
              return GridView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: cols,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 2.65,
                ),
                itemCount: businessNiches.length,
                itemBuilder: (_, idx) {
                  final n = businessNiches[idx];
                  final selected = _selectedNiche == n.id;
                  return _SelectableTile(
                    selected: selected,
                    isDark: isDark,
                    onTap: () => setState(() => _selectedNiche = n.id),
                    leading: CircleAvatar(
                      radius: 17,
                      backgroundColor: selected
                          ? KhataColors.brandIndigo
                          : (isDark
                                ? KhataColors.darkBg
                                : const Color(0xFFEEEFFE)),
                      child: Icon(
                        n.icon,
                        size: 18,
                        color: selected
                            ? Colors.white
                            : KhataColors.brandIndigo,
                      ),
                    ),
                    title: n.label(s.isHi),
                    trailingCheck: selected,
                  );
                },
              );
            },
          ),
        ),
        _StepFooter(
          stepIndex: 0,
          totalSteps: 4,
          enabled: _selectedNiche != null,
          buttonLabel: s.isHi ? 'आगे बढ़ें' : 'Continue',
          onPressed: () => setState(() => _step = 2),
        ),
      ],
    );
  }

  Widget _buildLanguageStep(BuildContext context, AppStrings s, bool isDark) {
    final currentLang = ref.watch(localeProvider);
    final langs = [
      (code: 'en', badge: 'A', native: 'English', sub: 'English'),
      (code: 'hi', badge: 'अ', native: 'हिन्दी', sub: 'Hindi'),
      (code: 'mr', badge: 'म', native: 'मराठी', sub: 'Marathi'),
      (code: 'ta', badge: 'த', native: 'தமிழ்', sub: 'Tamil'),
    ];

    return Column(
      key: const ValueKey('step-2'),
      children: [
        _StepHeader(
          title: s.isHi ? 'अपनी भाषा चुनें' : 'Choose your language',
          onBack: () => setState(() => _step = 1),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              s.isHi
                  ? 'ऑफ़लाइन ऐप भाषा — आप इसे सेटिंग्स से कभी भी बदल सकते हैं।'
                  : '100% offline UI language. You can switch anytime in Settings.',
              style: TextStyle(
                fontSize: 13,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 2.3,
            ),
            itemCount: langs.length,
            itemBuilder: (_, idx) {
              final l = langs[idx];
              final selected = currentLang == l.code;
              return _SelectableTile(
                selected: selected,
                isDark: isDark,
                onTap: () => setAppLocale(ref, l.code),
                leading: CircleAvatar(
                  radius: 19,
                  backgroundColor: selected
                      ? KhataColors.brandIndigo
                      : (isDark ? KhataColors.darkBg : const Color(0xFFEEEFFE)),
                  child: Text(
                    l.badge,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: selected ? Colors.white : KhataColors.brandIndigo,
                    ),
                  ),
                ),
                title: l.native,
                subtitle: l.sub,
                trailingCheck: selected,
              );
            },
          ),
        ),
        _StepFooter(
          stepIndex: 1,
          totalSteps: 4,
          enabled: true,
          buttonLabel: s.isHi ? 'आगे बढ़ें' : 'Continue',
          onPressed: () => setState(() => _step = 3),
        ),
      ],
    );
  }

  Widget _buildLocationStep(BuildContext context, AppStrings s, bool isDark) {
    return Column(
      key: const ValueKey('step-3'),
      children: [
        _StepHeader(
          title: s.isHi ? 'आपकी दुकान कहाँ है?' : 'Where is your shop?',
          onBack: () => setState(() => _step = 2),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            children: [
              Center(
                child: SizedBox(
                  height: 160,
                  width: 240,
                  child: CustomPaint(
                    painter: _CurrencyGlobePainter(isDark: isDark),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _shopNameCtrl,
                decoration: InputDecoration(
                  labelText: s.isHi ? 'दुकान का नाम' : 'Shop Name',
                  prefixIcon: const Icon(Icons.storefront_outlined),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _country.code,
                decoration: InputDecoration(
                  labelText: s.isHi
                      ? 'देश / टैक्स नियम'
                      : 'Country / Tax Region',
                ),
                items: [
                  for (final c in _countryPresets)
                    DropdownMenuItem(
                      value: c.code,
                      child: Row(
                        children: [
                          Text(c.flag, style: const TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          Text(c.countryName),
                        ],
                      ),
                    ),
                ],
                onChanged: (code) {
                  if (code == null) return;
                  setState(() {
                    _country = _countryPresets.firstWhere(
                      (c) => c.code == code,
                    );
                  });
                },
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).cardTheme.color,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: isDark
                          ? KhataColors.darkBg
                          : const Color(0xFFEEEFFE),
                      child: Text(
                        _country.symbol,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: KhataColors.brandIndigo,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${_country.currencyName}  •  ${_country.currencyCode}',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    Chip(
                      label: Text(
                        _country.taxMode.name,
                        style: const TextStyle(fontSize: 11),
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _StepFooter(
          stepIndex: 2,
          totalSteps: 4,
          enabled: true,
          buttonLabel: s.isHi ? 'आगे बढ़ें' : 'Continue',
          onPressed: () => setState(() => _step = 4),
        ),
      ],
    );
  }

  Widget _buildGstStep(BuildContext context, AppStrings s, bool isDark) {
    final taxLabel =
        _country.taxMode == TaxMode.uaeVat ||
            _country.taxMode == TaxMode.saudiZatca
        ? (s.isHi ? 'क्या आप VAT लेते हैं?' : 'Do you charge VAT?')
        : (s.isHi ? 'क्या आप GST लेते हैं?' : 'Do you charge GST?');

    Widget choiceCard({
      required bool registered,
      required IconData icon,
      required String title,
    }) {
      final selected = _gstRegistered == registered;
      final border = selected
          ? KhataColors.brandIndigo
          : (isDark ? KhataColors.darkBorder : KhataColors.lightBorder);
      final bg = selected
          ? (isDark
                ? KhataColors.brandIndigo.withOpacity(0.18)
                : const Color(0xFFF3F4FF))
          : (isDark ? KhataColors.darkCard : Colors.white);

      return Expanded(
        child: Material(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: () => setState(() => _gstRegistered = registered),
            borderRadius: BorderRadius.circular(16),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: border, width: selected ? 1.8 : 1.0),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: selected
                            ? KhataColors.brandIndigo
                            : (isDark
                                  ? KhataColors.darkBg
                                  : const Color(0xFFEEEFFE)),
                        child: Icon(
                          icon,
                          color: selected
                              ? Colors.white
                              : KhataColors.brandIndigo,
                          size: 20,
                        ),
                      ),
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: selected
                              ? KhataColors.brandIndigo
                              : Colors.transparent,
                          border: Border.all(
                            color: selected
                                ? KhataColors.brandIndigo
                                : KhataColors.mutedSlate.withOpacity(0.45),
                            width: 1.8,
                          ),
                        ),
                        child: selected
                            ? const Icon(
                                Icons.check,
                                size: 14,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: selected ? KhataColors.brandIndigo : null,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      key: const ValueKey('step-4'),
      children: [
        _StepHeader(title: taxLabel, onBack: () => setState(() => _step = 3)),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            children: [
              Row(
                children: [
                  choiceCard(
                    registered: true,
                    icon: Icons.verified_outlined,
                    title: s.isHi ? 'हाँ, रजिस्टर्ड है' : 'Yes, registered',
                  ),
                  const SizedBox(width: 12),
                  choiceCard(
                    registered: false,
                    icon: Icons.receipt_outlined,
                    title: s.isHi ? 'रजिस्टर्ड नहीं है' : 'Not registered',
                  ),
                ],
              ),
              if (_gstRegistered == true) ...[
                const SizedBox(height: 18),
                TextField(
                  controller: _gstinCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: s.isHi
                        ? 'GSTIN / टैक्स नंबर (वैकल्पिक)'
                        : 'GSTIN / Tax ID (Optional)',
                    hintText: '27AAAAA0000A1Z5',
                    prefixIcon: const Icon(Icons.badge_outlined),
                  ),
                ),
              ],
            ],
          ),
        ),
        _StepFooter(
          stepIndex: 3,
          totalSteps: 4,
          enabled: !_saving && _gstRegistered != null,
          buttonLabel: _saving
              ? (s.isHi ? 'शुरू हो रहा है...' : 'Setting up...')
              : (s.isHi ? 'बिक्री शुरू करें (Start selling)' : 'Start selling'),
          onPressed: _finishToReadyCatalog,
        ),
      ],
    );
  }
}

class _FeatureBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg;
  const _FeatureBadge({
    required this.icon,
    required this.label,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: KhataColors.brandIndigo),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  final String title;
  final VoidCallback onBack;
  const _StepHeader({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 10, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: const Icon(Icons.chevron_left, size: 28),
          ),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectableTile extends StatelessWidget {
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;
  final Widget leading;
  final String title;
  final String? subtitle;
  final bool trailingCheck;

  const _SelectableTile({
    required this.selected,
    required this.isDark,
    required this.onTap,
    required this.leading,
    required this.title,
    this.subtitle,
    this.trailingCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark
              ? KhataColors.brandIndigo.withOpacity(0.18)
              : const Color(0xFFF3F4FF))
        : (isDark ? KhataColors.darkCard : Colors.white);
    final border = selected
        ? KhataColors.brandIndigo
        : (isDark ? KhataColors.darkBorder : KhataColors.lightBorder);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: border, width: selected ? 1.8 : 1.0),
          ),
          child: Row(
            children: [
              leading,
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: selected ? KhataColors.brandIndigo : null,
                      ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (trailingCheck)
                const Icon(
                  Icons.check_circle,
                  size: 18,
                  color: KhataColors.brandIndigo,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepFooter extends StatelessWidget {
  final int stepIndex;
  final int totalSteps;
  final bool enabled;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _StepFooter({
    required this.stepIndex,
    required this.totalSteps,
    required this.enabled,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < totalSteps; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  height: 6,
                  width: i == stepIndex ? 22 : 6,
                  decoration: BoxDecoration(
                    color: i == stepIndex
                        ? KhataColors.brandIndigo
                        : KhataColors.mutedSlate.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
                shape: const StadiumBorder(),
                textStyle: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: enabled ? onPressed : null,
              child: Text(buttonLabel),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopIllustrationPainter extends CustomPainter {
  final bool isDark;
  _ShopIllustrationPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final pLight = Paint()
      ..color = isDark ? const Color(0xFF394178) : const Color(0xFFC5CBFA);
    final pMid = Paint()
      ..color = isDark ? const Color(0xFF4C56A8) : const Color(0xFF8C97F5);
    final pMain = Paint()..color = KhataColors.brandIndigo;
    final pDark = Paint()..color = KhataColors.brandNavy;

    // Ground & clouds
    canvas.drawLine(
      Offset(8, h * 0.88),
      Offset(w - 8, h * 0.88),
      Paint()
        ..color = pMid.color
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.28, h * 0.08, 86, 26),
        const Radius.circular(14),
      ),
      pLight,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.66, h * 0.24, 60, 18),
        const Radius.circular(12),
      ),
      pLight,
    );

    // Side trees
    canvas.drawCircle(Offset(w * 0.14, h * 0.68), 24, pLight);
    canvas.drawCircle(Offset(w * 0.14, h * 0.56), 17, pLight);
    canvas.drawCircle(Offset(w * 0.86, h * 0.68), 24, pLight);
    canvas.drawCircle(Offset(w * 0.86, h * 0.56), 17, pLight);

    // Shop body
    final body = Rect.fromLTWH(w * 0.23, h * 0.34, w * 0.54, h * 0.54);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, const Radius.circular(10)),
      pMid,
    );

    // Roof awning stripes
    final awningRect = Rect.fromLTWH(w * 0.20, h * 0.34, w * 0.60, h * 0.16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(awningRect, const Radius.circular(8)),
      pMain,
    );
    final stripeW = awningRect.width / 7;
    for (int i = 1; i < 7; i += 2) {
      canvas.drawRect(
        Rect.fromLTWH(
          awningRect.left + stripeW * i,
          awningRect.top,
          stripeW,
          awningRect.height,
        ),
        Paint()
          ..color = isDark ? const Color(0xFF8C97F5) : const Color(0xFFE3E6FE),
      );
    }

    // Door & window
    final door = Rect.fromLTWH(w * 0.29, h * 0.57, w * 0.16, h * 0.31);
    canvas.drawRRect(
      RRect.fromRectAndRadius(door, const Radius.circular(4)),
      pDark,
    );
    final window = Rect.fromLTWH(w * 0.50, h * 0.57, w * 0.21, h * 0.19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(window, const Radius.circular(4)),
      pLight,
    );

    // OPEN badge
    final sign = Rect.fromLTWH(door.left + 4, door.top + 8, door.width - 8, 16);
    canvas.drawRRect(
      RRect.fromRectAndRadius(sign, const Radius.circular(3)),
      Paint()..color = Colors.white,
    );
    final tp = TextPainter(
      text: const TextSpan(
        text: 'OPEN',
        style: TextStyle(
          color: KhataColors.brandIndigo,
          fontSize: 9,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(
      canvas,
      Offset(sign.left + (sign.width - tp.width) / 2, sign.top + 2),
    );
  }

  @override
  bool shouldRepaint(covariant _ShopIllustrationPainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}

class _CurrencyGlobePainter extends CustomPainter {
  final bool isDark;
  _CurrencyGlobePainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(
      center,
      58,
      Paint()
        ..color = isDark ? const Color(0xFF282D4F) : const Color(0xFFEDEFFE),
    );
    final symbols = [
      (Offset(center.dx - 54, center.dy - 6), r'$'),
      (Offset(center.dx - 24, center.dy - 46), '€'),
      (Offset(center.dx + 28, center.dy - 44), '£'),
      (Offset(center.dx + 54, center.dy + 2), '¥'),
      (Offset(center.dx, center.dy + 6), '₹'),
    ];
    for (int i = 0; i < symbols.length; i++) {
      final (pos, sym) = symbols[i];
      final radius = i == 4 ? 24.0 : 18.0;
      canvas.drawCircle(
        pos,
        radius,
        Paint()
          ..color = i == 4 ? KhataColors.brandNavy : KhataColors.brandIndigo,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: sym,
          style: TextStyle(
            color: Colors.white,
            fontSize: i == 4 ? 22 : 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _CurrencyGlobePainter oldDelegate) =>
      oldDelegate.isDark != isDark;
}
