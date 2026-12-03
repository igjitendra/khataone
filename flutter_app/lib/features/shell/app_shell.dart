import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Adaptive app shell for Mobile (Khazana-style bottom nav with raised center Scan button)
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

  Future<void> _handleCenterScan() async {
    await context.push('/scanner');
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final bizAsync = ref.watch(businessProvider);
    final pins = ref.watch(staffPinsProvider).valueOrNull ?? [];
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final lowStockCount = products
        .where((p) => p.isLowStock || p.isOutOfStock)
        .length;
    final isLocked = ref.watch(appLockedProvider);
    final isWide = MediaQuery.of(context).size.width >= 820;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isLocked && pins.isNotEmpty) {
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
                  child: const Icon(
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
          if (pins.isNotEmpty) ...[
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
              ref.read(themeModeProvider.notifier).state =
                  cur == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
            },
            child: Icon(
              isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          _TopActionPill(
            tooltip: s.isHi ? 'कम स्टॉक अलर्ट' : 'Stock Alerts',
            isDark: isDark,
            badgeCount: lowStockCount,
            onTap: () => context.push('/stocktake'),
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

  static const double _barHeight = 62;
  static const double _scanProtrusion = 14;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final barBg = isDark ? KhataColors.navDarkBg : KhataColors.lightSurface;
    final borderColor = isDark
        ? KhataColors.navDarkBorder
        : KhataColors.lightBorder;
    final scaffoldBg = Theme.of(context).scaffoldBackgroundColor;

    return SizedBox(
      height: _barHeight + _scanProtrusion + bottomInset,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Main bottom bar container starting below the protruding top edge of the Scan button
          Positioned(
            top: _scanProtrusion,
            left: 0,
            right: 0,
            bottom: 0,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: barBg,
                border: Border(top: BorderSide(color: borderColor, width: 1)),
              ),
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: Row(
                  children: [
                    _BottomTabButton(
                      item: destinations[0],
                      selected: currentIndex == 0,
                      isDark: isDark,
                      onTap: () => onTap(0),
                    ),
                    _BottomTabButton(
                      item: destinations[1],
                      selected: currentIndex == 1,
                      isDark: isDark,
                      onTap: () => onTap(1),
                    ),
                    const SizedBox(width: 74),
                    _BottomTabButton(
                      item: destinations[2],
                      selected: currentIndex == 2,
                      isDark: isDark,
                      onTap: () => onTap(2),
                    ),
                    _BottomTabButton(
                      item: destinations[3],
                      selected: currentIndex == 3,
                      isDark: isDark,
                      onTap: () => onTap(3),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Center raised circular Scan button matching the Khazana Home screenshot
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Center(
              child: Semantics(
                button: true,
                label: scanTooltip,
                child: Tooltip(
                  message: scanTooltip,
                  child: Container(
                    width: 60,
                    height: 60,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scaffoldBg,
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: KhataColors.navIndigo.withOpacity(
                              isDark ? 0.36 : 0.28,
                            ),
                            blurRadius: 14,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Material(
                        shape: const CircleBorder(),
                        clipBehavior: Clip.antiAlias,
                        color: Colors.transparent,
                        child: Ink(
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
                            onTap: onScanTap,
                            child: const Center(
                              child: Icon(
                                Icons.qr_code_scanner_rounded,
                                color: Colors.white,
                                size: 26,
                              ),
                            ),
                          ),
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

class _BottomTabButton extends StatelessWidget {
  final _NavTabItem item;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  const _BottomTabButton({
    required this.item,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = isDark
        ? KhataColors.navIndigoLight
        : KhataColors.brandIndigo;
    final inactiveColor = isDark
        ? KhataColors.navInactive
        : KhataColors.mutedSlate;
    final color = selected ? activeColor : inactiveColor;

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(selected ? item.selected : item.icon, color: color, size: 22),
            const SizedBox(height: 3),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: color,
              ),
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
