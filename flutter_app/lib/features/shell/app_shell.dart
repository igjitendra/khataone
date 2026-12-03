import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Adaptive app shell for Mobile (Bottom Navigation) & Desktop/Tablet (Side NavigationRail).
/// Opens directly into the local workspace with zero login gates.
class AppShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const AppShell({super.key, required this.navigationShell});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _promptShown = false;

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bizAsync = ref.watch(businessProvider);
    final pins = ref.watch(staffPinsProvider).valueOrNull ?? [];
    final isLocked = ref.watch(appLockedProvider);
    final isWide = MediaQuery.of(context).size.width >= 820;

    if (isLocked && pins.isNotEmpty) {
      return _LocalPinLockScreen(businessId: bizAsync.valueOrNull?.id ?? '');
    }

    bizAsync.whenData((biz) {
      if (!biz.setupCompleted && !_promptShown) {
        _promptShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _showOptionalQuickSetup(context, biz);
        });
      }
    });

    final destinations = [
      (icon: Icons.point_of_sale_outlined, selected: Icons.point_of_sale, label: s.tabPos),
      (icon: Icons.receipt_long_outlined, selected: Icons.receipt_long, label: s.tabSales),
      (icon: Icons.inventory_2_outlined, selected: Icons.inventory_2, label: s.tabProducts),
      (icon: Icons.people_outline, selected: Icons.people, label: s.tabKhata),
      (icon: Icons.grid_view_outlined, selected: Icons.grid_view, label: s.tabMore),
    ];

    void onTap(int idx) {
      widget.navigationShell.goBranch(
        idx,
        initialLocation: idx == widget.navigationShell.currentIndex,
      );
    }

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: InkWell(
          onTap: () => context.push('/businesses'),
          borderRadius: BorderRadius.circular(10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: KhataColors.brandNavy,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(Icons.storefront_rounded, color: Colors.white, size: 20),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        bizAsync.valueOrNull?.name ?? s.appName,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                      ),
                      const Icon(Icons.arrow_drop_down, size: 18),
                    ],
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: KhataColors.emerald,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        s.offlineBadge,
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          if (pins.isNotEmpty)
            IconButton(
              tooltip: 'Lock Counter',
              onPressed: () => ref.read(appLockedProvider.notifier).state = true,
              icon: const Icon(Icons.lock_outline),
            ),
          IconButton(
            tooltip: 'EN / हिन्दी',
            onPressed: () {
              final cur = ref.read(localeProvider);
              ref.read(localeProvider.notifier).state = cur == 'en' ? 'hi' : 'en';
            },
            icon: Text(
              s.isHi ? 'EN' : 'हि',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
            ),
          ),
          IconButton(
            tooltip: 'Theme',
            onPressed: () {
              final cur = ref.read(themeModeProvider);
              ref.read(themeModeProvider.notifier).state =
                  cur == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
            },
            icon: Icon(
              Theme.of(context).brightness == Brightness.dark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: widget.navigationShell.currentIndex,
                  onDestinationSelected: onTap,
                  labelType: NavigationRailLabelType.all,
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selected),
                        label: Text(d.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1),
                Expanded(child: widget.navigationShell),
              ],
            )
          : widget.navigationShell,
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: widget.navigationShell.currentIndex,
              onDestinationSelected: onTap,
              destinations: [
                for (final d in destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selected),
                    label: d.label,
                  ),
              ],
            ),
    );
  }

  Future<void> _showOptionalQuickSetup(BuildContext context, BusinessProfile biz) async {
    final s = ref.read(stringsProvider);
    final nameCtrl = TextEditingController(text: biz.name);
    final gstCtrl = TextEditingController(text: biz.gstin);
    final upiCtrl = TextEditingController(text: biz.upiId);
    var selectedTax = biz.taxMode;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(s.shopSetupTitle),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    s.isHi
                        ? 'कोई लॉगिन या खाता जरूरी नहीं है। सब डेटा आपके डिवाइस पर सुरक्षित रहता है।'
                        : 'No login or account required. All data stays locally on your device.',
                    style: Theme.of(ctx).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nameCtrl,
                    decoration: InputDecoration(labelText: s.isHi ? 'दुकान का नाम' : 'Shop Name'),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<TaxMode>(
                    value: selectedTax,
                    decoration: InputDecoration(labelText: s.isHi ? 'टैक्स मोड' : 'Tax Mode'),
                    items: const [
                      DropdownMenuItem(value: TaxMode.indiaGst, child: Text('India GST (CGST/SGST/IGST)')),
                      DropdownMenuItem(value: TaxMode.uaeVat, child: Text('UAE / Standard VAT')),
                      DropdownMenuItem(value: TaxMode.saudiZatca, child: Text('Saudi ZATCA Fatoora')),
                      DropdownMenuItem(value: TaxMode.none, child: Text('No Tax / Composition')),
                    ],
                    onChanged: (v) => setState(() => selectedTax = v ?? TaxMode.indiaGst),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: gstCtrl,
                    decoration: const InputDecoration(labelText: 'GSTIN / Tax ID (Optional)'),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: upiCtrl,
                    decoration: const InputDecoration(labelText: 'UPI ID for QR Pay (Optional)'),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await ref.read(businessProvider.notifier).updateProfile(biz.copyWith(setupCompleted: true));
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(s.skipForNow),
            ),
            FilledButton(
              onPressed: () async {
                final updated = biz.copyWith(
                  name: nameCtrl.text.trim().isEmpty ? 'My Shop' : nameCtrl.text.trim(),
                  gstin: gstCtrl.text.trim().toUpperCase(),
                  upiId: upiCtrl.text.trim(),
                  taxMode: selectedTax,
                  setupCompleted: true,
                );
                await ref.read(businessProvider.notifier).updateProfile(updated);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Text(s.isHi ? 'शुरू करें' : 'Start Billing'),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocalPinLockScreen extends ConsumerStatefulWidget {
  final String businessId;
  const _LocalPinLockScreen({required this.businessId});

  @override
  ConsumerState<_LocalPinLockScreen> createState() => _LocalPinLockScreenState();
}

class _LocalPinLockScreenState extends ConsumerState<_LocalPinLockScreen> {
  final _pinCtrl = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pinCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock_rounded, size: 42, color: KhataColors.brandNavy),
                  const SizedBox(height: 12),
                  const Text('Counter Locked', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    onSubmitted: (_) => _unlock(),
                    decoration: InputDecoration(labelText: 'Enter Local PIN', errorText: _error),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(onPressed: _unlock, child: const Text('Unlock')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _unlock() async {
    final staff = await ref.read(khataDbProvider).verifyStaffPin(widget.businessId, _pinCtrl.text);
    if (staff != null) {
      ref.read(appLockedProvider.notifier).state = false;
    } else {
      setState(() => _error = 'Incorrect PIN');
    }
  }
}
