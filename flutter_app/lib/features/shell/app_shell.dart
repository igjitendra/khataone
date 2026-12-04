import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Adaptive app shell for Mobile (Floating pill bottom nav + right circular Scan button)
/// and Desktop/Tablet (Side NavigationRail).
/// Opens directly into the local workspace with zero login gates.
class AppShell extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  const AppShell({super.key, required this.navigationShell});

  @override
  ConsumerState<AppShell> createState() => _AppShellState();
}

class _AppShellState extends ConsumerState<AppShell> {
  bool _promptShown = false;
  bool _launchLockChecked = false;

  Future<void> _handleCenterScan() async {
    await context.push('/scanner');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bizAsync = ref.watch(businessProvider);
    final pins = ref.watch(staffPinsProvider).valueOrNull ?? [];
    final staff = ref.watch(staffMembersProvider).valueOrNull ?? [];
    final hasAnyPin =
        pins.isNotEmpty || staff.any((m) => m.isActive && m.pinHash.isNotEmpty);
    final lockPrefs = ref.watch(appLockPrefsProvider).valueOrNull;
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final lowStockCount = products
        .where((p) => p.isLowStock || p.isOutOfStock)
        .length;
    final isLocked = ref.watch(appLockedProvider);
    final isWide = MediaQuery.of(context).size.width >= 820;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!_launchLockChecked && lockPrefs != null && hasAnyPin) {
      _launchLockChecked = true;
      if (lockPrefs.lockOnLaunch && !isLocked) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) ref.read(appLockedProvider.notifier).state = true;
        });
      }
    }

    if (isLocked && hasAnyPin) {
      return _LocalPinLockScreen(businessId: bizAsync.valueOrNull?.id ?? '');
    }

    bizAsync.whenData((biz) {
      if (!biz.setupCompleted && !_promptShown) {
        _promptShown = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) context.go('/onboarding');
        });
      }
    });

    final destinations = [
      (
        icon: Icons.home_outlined,
        selected: Icons.home_rounded,
        label: s.tabHome,
      ),
      (
        icon: Icons.inventory_2_outlined,
        selected: Icons.inventory_2_rounded,
        label: s.tabProducts,
      ),
      (
        icon: Icons.receipt_long_outlined,
        selected: Icons.receipt_long_rounded,
        label: s.tabSales,
      ),
      (
        icon: Icons.grid_view_outlined,
        selected: Icons.grid_view_rounded,
        label: s.tabManage,
      ),
    ];

    void onTap(int idx) {
      widget.navigationShell.goBranch(
        idx,
        initialLocation: idx == widget.navigationShell.currentIndex,
      );
    }

    return Scaffold(
      appBar: AppBar(
        toolbarHeight: 62,
        titleSpacing: 16,
        backgroundColor: isDark ? KhataColors.darkBg : KhataColors.lightSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: InkWell(
          onTap: () => context.push('/businesses'),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 38,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        KhataColors.navIndigoLight,
                        KhataColors.navIndigoDeep,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: [
                      BoxShadow(
                        color: KhataColors.navIndigo.withOpacity(0.28),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child:
                      (bizAsync.valueOrNull?.logoPath.isNotEmpty == true &&
                          File(bizAsync.valueOrNull!.logoPath).existsSync())
                      ? Image.file(
                          File(bizAsync.valueOrNull!.logoPath),
                          fit: BoxFit.cover,
                        )
                      : const Icon(
                          Icons.storefront_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              bizAsync.valueOrNull?.name ?? s.appName,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Icon(Icons.arrow_drop_down, size: 18),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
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
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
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
        actions: [
          if (hasAnyPin) ...[
            _TopActionPill(
              tooltip: 'Lock Counter',
              isDark: isDark,
              onTap: () => ref.read(appLockedProvider.notifier).state = true,
              child: const Icon(Icons.lock_outline, size: 18),
            ),
            const SizedBox(width: 8),
          ],
          _TopActionPill(
            tooltip: 'EN / हिन्दी',
            isDark: isDark,
            onTap: () {
              final cur = ref.read(localeProvider);
              setAppLocale(ref, cur == 'en' ? 'hi' : 'en');
            },
            child: Text(
              s.isHi ? 'EN' : 'हि',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
            ),
          ),
          const SizedBox(width: 8),
          _TopActionPill(
            tooltip: 'Theme',
            isDark: isDark,
            onTap: () {
              final cur = ref.read(themeModeProvider);
              setAppThemeMode(
                ref,
                cur == ThemeMode.light ? ThemeMode.dark : ThemeMode.light,
              );
            },
            child: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          _TopActionPill(
            tooltip: s.isHi ? 'कम स्टॉक अलर्ट' : 'Notifications',
            isDark: isDark,
            badgeCount: lowStockCount,
            onTap: () => context.push('/notifications'),
            child: const Icon(Icons.notifications_none_rounded, size: 19),
          ),
          const SizedBox(width: 14),
        ],
      ),
      body: isWide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: widget.navigationShell.currentIndex,
                  onDestinationSelected: onTap,
                  backgroundColor: isDark
                      ? KhataColors.navDarkBg
                      : KhataColors.lightSurface,
                  indicatorColor: KhataColors.navIndigo.withOpacity(0.18),
                  selectedIconTheme: IconThemeData(
                    color: isDark
                        ? KhataColors.navIndigoLight
                        : KhataColors.brandIndigo,
                  ),
                  selectedLabelTextStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? KhataColors.navIndigoLight
                        : KhataColors.brandIndigo,
                  ),
                  unselectedIconTheme: IconThemeData(
                    color: isDark
                        ? KhataColors.navInactive
                        : KhataColors.mutedSlate,
                  ),
                  unselectedLabelTextStyle: TextStyle(
                    fontSize: 12,
                    color: isDark
                        ? KhataColors.navInactive
                        : KhataColors.mutedSlate,
                  ),
                  labelType: NavigationRailLabelType.all,
                  leading: Padding(
                    padding: const EdgeInsets.only(top: 8, bottom: 14),
                    child: Tooltip(
                      message: s.tabScan,
                      child: Material(
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        color: Colors.transparent,
                        child: Ink(
                          width: 48,
                          height: 48,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                KhataColors.navIndigoLight,
                                KhataColors.navIndigoDeep,
                              ],
                            ),
                          ),
                          child: InkWell(
                            onTap: _handleCenterScan,
                            child: const Icon(
                              Icons.qr_code_scanner_rounded,
                              color: Colors.white,
                              size: 22,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  destinations: [
                    for (final d in destinations)
                      NavigationRailDestination(
                        icon: Icon(d.icon),
                        selectedIcon: Icon(d.selected),
                        label: Text(d.label),
                      ),
                  ],
                ),
                VerticalDivider(
                  width: 1,
                  color: isDark
                      ? KhataColors.navDarkBorder
                      : KhataColors.lightBorder,
                ),
                Expanded(child: widget.navigationShell),
              ],
            )
          : widget.navigationShell,
      bottomNavigationBar: isWide
          ? null
          : _KhazanaBottomNavBar(
              currentIndex: widget.navigationShell.currentIndex,
              destinations: destinations,
              scanTooltip: s.tabScan,
              onTap: onTap,
              onScanTap: _handleCenterScan,
            ),
    );
  }
}

class _TopActionPill extends StatelessWidget {
  final String tooltip;
  final bool isDark;
  final int badgeCount;
  final VoidCallback onTap;
  final Widget child;

  const _TopActionPill({
    required this.tooltip,
    required this.isDark,
    required this.onTap,
    required this.child,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? KhataColors.darkCard : KhataColors.lightBg;
    final border = isDark ? KhataColors.darkBorder : KhataColors.lightBorder;
    final fg = isDark ? Colors.white.withOpacity(0.92) : KhataColors.brandNavy;

    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: bg,
            shape: CircleBorder(side: BorderSide(color: border)),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Center(
                  child: IconTheme(
                    data: IconThemeData(color: fg, size: 18),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: fg),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              top: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
                decoration: BoxDecoration(
                  color: KhataColors.accentCoral,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: isDark
                        ? KhataColors.darkBg
                        : KhataColors.lightSurface,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  badgeCount > 99 ? '99+' : '$badgeCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

typedef _NavTabItem = ({IconData icon, IconData selected, String label});

class _KhazanaBottomNavBar extends StatelessWidget {
  final int currentIndex;
  final List<_NavTabItem> destinations;
  final String scanTooltip;
  final ValueChanged<int> onTap;
  final VoidCallback onScanTap;

  const _KhazanaBottomNavBar({
    required this.currentIndex,
    required this.destinations,
    required this.scanTooltip,
    required this.onTap,
    required this.onScanTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final pillBg = isDark ? KhataColors.darkCard : const Color(0xFFF6F7FA);
    final pillBorder = isDark
        ? KhataColors.darkBorder
        : const Color(0xFFE3E6F0);

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 8, 16, 10 + bottomInset),
      child: Row(
        children: [
          // Left floating pill containing the 4 tabs (active tab shows icon + label inside capsule)
          Expanded(
            child: Container(
              height: 60,
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: pillBg,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: pillBorder, width: 1.1),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(isDark ? 0.36 : 0.08),
                    blurRadius: 18,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (int i = 0; i < destinations.length; i++)
                    _FloatingPillTabItem(
                      item: destinations[i],
                      selected: currentIndex == i,
                      isDark: isDark,
                      onTap: () => onTap(i),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Right detached circular Scan button (replacing the '+' position from reference)
          Semantics(
            button: true,
            label: scanTooltip,
            child: Tooltip(
              message: scanTooltip,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFEE483E)
                          .withOpacity(isDark ? 0.40 : 0.32),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  color: Colors.transparent,
                  child: Ink(
                    width: 58,
                    height: 58,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFFFF6658), Color(0xFFEC4238)],
                      ),
                    ),
                    child: InkWell(
                      onTap: onScanTap,
                      child: const Center(
                        child: Icon(
                          Icons.qr_code_scanner_rounded,
                          color: Colors.white,
                          size: 25,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FloatingPillTabItem extends StatelessWidget {
  final _NavTabItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _FloatingPillTabItem({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = isDark ? const Color(0xFF282D3D) : Colors.white;
    final activeFg = isDark ? Colors.white : const Color(0xFF141726);
    final inactiveFg = isDark
        ? KhataColors.navInactive
        : const Color(0xFF8C92A4);

    if (selected) {
      return Flexible(
        flex: 0,
        child: Semantics(
          selected: true,
          label: item.label,
          child: Material(
            color: activeBg,
            borderRadius: BorderRadius.circular(26),
            elevation: isDark ? 0 : 1,
            shadowColor: Colors.black.withOpacity(0.08),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Container(
                height: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(26),
                  border: isDark
                      ? Border.all(color: const Color(0xFF363C52))
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(item.selected, color: activeFg, size: 21),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: activeFg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Expanded(
      child: Semantics(
        selected: false,
        label: item.label,
        child: Tooltip(
          message: item.label,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(26),
            child: SizedBox(
              height: double.infinity,
              child: Center(
                child: Icon(item.icon, color: inactiveFg, size: 22),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LocalPinLockScreen extends ConsumerStatefulWidget {
  final String businessId;
  const _LocalPinLockScreen({required this.businessId});

  @override
  ConsumerState<_LocalPinLockScreen> createState() =>
      _LocalPinLockScreenState();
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
                  const Icon(
                    Icons.lock_rounded,
                    size: 42,
                    color: KhataColors.brandNavy,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Counter Locked',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _pinCtrl,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    onSubmitted: (_) => _unlock(),
                    decoration: InputDecoration(
                      labelText: 'Enter Local PIN',
                      errorText: _error,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _unlock,
                      child: const Text('Unlock'),
                    ),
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
    final staff = await ref
        .read(khataDbProvider)
        .verifyStaffPin(widget.businessId, _pinCtrl.text);
    if (staff != null) {
      ref.read(appLockedProvider.notifier).state = false;
    } else {
      setState(() => _error = 'Incorrect PIN');
    }
  }
}
