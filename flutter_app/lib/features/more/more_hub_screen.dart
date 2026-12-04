import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/i18n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'account_subscription_screens.dart';

/// Khazana-style `Manage` screen — full feature hub with all 30 options,
/// top Profile & Shop Logo hero card, 6 grouped feature cards,
/// and 100% free offline-first destinations (no login, no subscriptions).
class MoreHubScreen extends ConsumerWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final account =
        ref.watch(accountProfileProvider).valueOrNull ?? const AccountProfile();
    final recycleCount = ref.watch(recycleBinProvider).valueOrNull?.length ?? 0;
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final alertCount = products
        .where((p) => p.isLowStock || p.isOutOfStock)
        .length;
    final langCode = ref.watch(localeProvider);
    final langLabel = AppStrings.supportedLanguages
        .firstWhere(
          (l) => l.code == langCode,
          orElse: () => AppStrings.supportedLanguages.first,
        )
        .label
        .split(' ')
        .first;
    final themeMode = ref.watch(themeModeProvider);
    final themeLabel = switch (themeMode) {
      ThemeMode.dark => s.isHi ? 'डार्क' : 'Dark',
      ThemeMode.system => s.isHi ? 'सिस्टम' : 'System',
      ThemeMode.light => s.isHi ? 'लाइट' : 'Light',
    };
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final shopName = biz?.name ?? s.appName;
    final ownerTitle = (biz?.ownerName.isNotEmpty == true)
        ? biz!.ownerName
        : (account.name.isNotEmpty ? account.name : 'Account');
    final phone = (biz?.phone.isNotEmpty == true) ? biz!.phone : account.phone;
    final email = (biz?.email.isNotEmpty == true) ? biz!.email : account.email;
    final contactSubtitle = [
      if (email.isNotEmpty) email,
      if (phone.isNotEmpty) phone,
    ].join(' • ');

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
      children: [
        // 1. Top Profile & Shop Logo Hero Card (tap to edit Owner, Logo, GST, Address & Payment details)
        _AccountHeroCard(
          accountTitle: ownerTitle,
          subtitle: contactSubtitle.isNotEmpty
              ? contactSubtitle
              : (s.isHi
                    ? 'ऑनर नेम, लोगो, GST व पेमेंट जोड़ें'
                    : 'Tap edit to add owner, logo, GST & payment details'),
          shopName: shopName,
          gstin: biz?.gstin ?? '',
          upiId: biz?.upiId ?? '',
          logoPath: biz?.logoPath ?? '',
          isDark: isDark,
          onEditTap: () => context.push('/profile'),
          onShopPillTap: () => context.push('/businesses'),
        ),
        const SizedBox(height: 12),

        // Group 1: Shop, Businesses, Staff, Lock, Attendance, Activity, Recycle, Hardware, Notifications
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.storefront_outlined,
              title: s.isHi ? 'दुकान सेटिंग्स' : 'Shop settings',
              trailingText: shopName,
              onTap: () => context.push('/settings'),
            ),
            _ManageRow(
              icon: Icons.business_outlined,
              title: s.isHi ? 'व्यापार / दुकानें' : 'Businesses',
              onTap: () => context.push('/businesses'),
            ),
            _ManageRow(
              icon: Icons.groups_outlined,
              title: s.isHi ? 'स्टाफ़ (Staff)' : 'Staff',
              onTap: () => context.push('/staff'),
            ),
            _ManageRow(
              icon: Icons.fingerprint_rounded,
              title: s.isHi ? 'ऐप लॉक (App lock)' : 'App lock',
              onTap: () => context.push('/app-lock'),
            ),
            _ManageRow(
              icon: Icons.event_available_outlined,
              title: s.isHi ? 'उपस्थिति व वेतन' : 'Attendance & salary',
              onTap: () => context.push('/attendance'),
            ),
            _ManageRow(
              icon: Icons.history_rounded,
              title: s.isHi ? 'गतिविधि लॉग' : 'Activity log',
              onTap: () => context.push('/activity-log'),
            ),
            _ManageRow(
              icon: Icons.delete_outline_rounded,
              title: s.isHi ? 'रीसायकल बिन' : 'Recycle bin',
              trailingText: recycleCount > 0 ? '$recycleCount' : null,
              onTap: () => context.push('/recycle-bin'),
            ),
            _ManageRow(
              icon: Icons.memory_rounded,
              title: s.isHi ? 'हार्डवेयर व प्रिंटर' : 'Hardware',
              onTap: () => context.push('/hardware'),
            ),
            _ManageRow(
              icon: Icons.notifications_none_rounded,
              title: s.isHi ? 'सूचनाएँ व अलर्ट' : 'Notifications',
              trailingText: alertCount > 0 ? '$alertCount' : null,
              onTap: () => context.push('/notifications'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 2: Backup, Export All Data, Multi-device Sync
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.verified_user_outlined,
              iconColor: KhataColors.accentCoral,
              title: s.isHi ? 'बैकअप व रीस्टोर' : 'Backup & Restore',
              onTap: () => context.push('/backup'),
            ),
            _ManageRow(
              icon: Icons.storage_outlined,
              title: s.isHi ? 'पूरा डेटा एक्सपोर्ट करें' : 'Export all my data',
              onTap: () => context.push('/export-all'),
            ),
            _ManageRow(
              icon: Icons.sync_rounded,
              title: s.isHi ? 'मल्टी-डिवाइस सिंक' : 'Multi-device sync',
              onTap: () => context.push('/sync'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 3: Day Book, Cash & Bank, Books, Order from Distributor, Inventory, Reports
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.menu_book_outlined,
              title: s.isHi ? 'रोज़नामचा (Day Book)' : 'Day Book',
              onTap: () => context.push('/day-book'),
            ),
            _ManageRow(
              icon: Icons.account_balance_outlined,
              title: s.isHi ? 'कैश व बैंक' : 'Cash & bank',
              onTap: () => context.push('/cash-bank'),
            ),
            _ManageRow(
              icon: Icons.balance_outlined,
              title: s.isHi ? 'खाताबही (Books)' : 'Books',
              onTap: () => context.push('/books'),
            ),
            _ManageRow(
              icon: Icons.local_shipping_outlined,
              title: s.isHi ? 'डिस्ट्रीब्यूटर ऑर्डर' : 'Order from distributor',
              onTap: () => context.push('/purchase-orders'),
            ),
            _ManageRow(
              icon: Icons.hub_outlined,
              title: s.isHi ? 'इन्वेंटरी' : 'Inventory',
              onTap: () => context.push('/stocktake'),
            ),
            _ManageRow(
              icon: Icons.trending_up_rounded,
              title: s.isHi ? 'रिपोर्ट्स (Reports)' : 'Reports',
              onTap: () => context.push('/reports'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 4: Print Kit, Invoice Templates, Refer, Loyalty, Offers, Online Catalog, Print Labels, Store Connect
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.note_alt_outlined,
              title: s.isHi ? 'शॉप प्रिंट किट' : 'Shop print kit',
              onTap: () => context.push('/printkit'),
            ),
            _ManageRow(
              icon: Icons.palette_outlined,
              title: s.isHi ? 'इनवॉइस टेम्पलेट्स' : 'Invoice templates',
              onTap: () => context.push('/invoice-templates'),
            ),
            _ManageRow(
              icon: Icons.volunteer_activism_outlined,
              title: s.isHi ? 'रेफ़र व रिवॉर्ड' : 'Refer & earn',
              onTap: () => context.push('/refer'),
            ),
            _ManageRow(
              icon: Icons.card_giftcard_outlined,
              title: s.isHi ? 'लॉयल्टी पॉइंट्स' : 'Loyalty points',
              onTap: () => context.push('/offers?tab=loyalty'),
            ),
            _ManageRow(
              icon: Icons.local_offer_outlined,
              title: s.isHi ? 'ऑफ़र (Offers)' : 'Offers',
              onTap: () => context.push('/offers?tab=offers'),
            ),
            _ManageRow(
              icon: Icons.language_rounded,
              title: s.isHi ? 'ऑनलाइन कैटलॉग' : 'Online catalog',
              onTap: () => context.push('/online-catalog'),
            ),
            _ManageRow(
              icon: Icons.print_outlined,
              title: s.isHi ? 'प्रिंट लेबल्स' : 'Print labels',
              onTap: () => context.push('/print-labels'),
            ),
            _ManageRow(
              icon: Icons.electrical_services_outlined,
              title: s.isHi ? 'स्टोर कनेक्ट' : 'Store Connect',
              onTap: () => context.push('/store-connect'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 5: Theme & Language
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.contrast_rounded,
              title: s.isHi ? 'थीम (Theme)' : 'Theme',
              trailingText: themeLabel,
              onTap: () => _pickTheme(context, ref, themeMode, s.isHi),
            ),
            _ManageRow(
              icon: Icons.translate_rounded,
              title: s.isHi ? 'भाषा (Language)' : 'Language',
              trailingText: langLabel,
              onTap: () => _pickLanguage(context, ref, langCode),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 6: Help & support, Rate, About
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.support_outlined,
              title: s.isHi ? 'सहायता व FAQ' : 'Help & support',
              onTap: () => context.push('/help'),
            ),
            _ManageRow(
              icon: Icons.star_outline_rounded,
              iconColor: const Color(0xFFE5A024),
              title: s.isHi ? '${s.appName} को रेट करें' : 'Rate ${s.appName}',
              onTap: () => showRateAppSheet(context, ref),
            ),
            _ManageRow(
              icon: Icons.info_outline_rounded,
              title: s.isHi ? '${s.appName} के बारे में' : 'About ${s.appName}',
              onTap: () => context.push('/about'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            '${s.appName} • v1.0.0 (100% Free & Offline)',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  void _pickTheme(
    BuildContext context,
    WidgetRef ref,
    ThemeMode current,
    bool isHi,
  ) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final opt in [
              (
                mode: ThemeMode.light,
                label: isHi ? 'लाइट (Light)' : 'Light',
                icon: Icons.light_mode_outlined,
              ),
              (
                mode: ThemeMode.dark,
                label: isHi ? 'डार्क (Dark)' : 'Dark',
                icon: Icons.dark_mode_outlined,
              ),
              (
                mode: ThemeMode.system,
                label: isHi ? 'सिस्टम (System default)' : 'System default',
                icon: Icons.brightness_auto_outlined,
              ),
            ])
              ListTile(
                leading: Radio<ThemeMode>(
                  value: opt.mode,
                  groupValue: current,
                  onChanged: (v) async {
                    if (v != null) await setAppThemeMode(ref, v);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                title: Row(
                  children: [
                    Icon(opt.icon, size: 19),
                    const SizedBox(width: 10),
                    Text(
                      opt.label,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                onTap: () async {
                  await setAppThemeMode(ref, opt.mode);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  void _pickLanguage(BuildContext context, WidgetRef ref, String current) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final l in AppStrings.supportedLanguages)
              ListTile(
                leading: Radio<String>(
                  value: l.code,
                  groupValue: current,
                  onChanged: (v) async {
                    if (v != null) await setAppLocale(ref, v);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                title: Text(
                  l.label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                onTap: () async {
                  await setAppLocale(ref, l.code);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }
}

class _AccountHeroCard extends StatelessWidget {
  final String accountTitle;
  final String subtitle;
  final String shopName;
  final String gstin;
  final String upiId;
  final String logoPath;
  final bool isDark;
  final VoidCallback onEditTap;
  final VoidCallback onShopPillTap;

  const _AccountHeroCard({
    required this.accountTitle,
    required this.subtitle,
    required this.shopName,
    required this.gstin,
    required this.upiId,
    required this.logoPath,
    required this.isDark,
    required this.onEditTap,
    required this.onShopPillTap,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? KhataColors.darkCard : Colors.white;
    final border = isDark ? KhataColors.darkBorder : KhataColors.lightBorder;
    final hasLogo = logoPath.isNotEmpty && File(logoPath).existsSync();

    return Material(
      color: surface,
      borderRadius: BorderRadius.circular(20),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onEditTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border),
          ),
          child: Stack(
            children: [
              // Top Indigo Gradient Banner with Bokeh Circles
              Container(
                height: 62,
                width: double.infinity,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF424EC9), Color(0xFF2E38A6)],
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: 26,
                      top: -16,
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.08),
                        ),
                      ),
                    ),
                    Positioned(
                      right: -12,
                      bottom: -24,
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.06),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Card Body below banner
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 70, 16, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            accountTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: isDark
                                  ? KhataColors.navInactive
                                  : KhataColors.mutedSlate,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              InkWell(
                                onTap: onShopPillTap,
                                borderRadius: BorderRadius.circular(20),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KhataColors.softIndigo(isDark),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.storefront_rounded,
                                        size: 14,
                                        color: isDark
                                            ? KhataColors.navIndigoLight
                                            : KhataColors.brandIndigo,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        shopName,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: isDark
                                              ? KhataColors.navIndigoLight
                                              : KhataColors.brandIndigo,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              if (gstin.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KhataColors.softEmerald(isDark),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'GST: $gstin',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: KhataColors.emerald,
                                    ),
                                  ),
                                ),
                              if (upiId.isNotEmpty)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: KhataColors.softIndigo(isDark),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    'UPI: $upiId',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? KhataColors.navIndigoLight
                                          : KhataColors.brandIndigo,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Material(
                      color: isDark
                          ? KhataColors.darkSurface
                          : KhataColors.lightBg,
                      shape: CircleBorder(side: BorderSide(color: border)),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onEditTap,
                        child: const SizedBox(
                          width: 38,
                          height: 38,
                          child: Icon(Icons.edit_outlined, size: 18),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Overlapping Avatar / Shop Logo Circle
              Positioned(
                left: 16,
                top: 26,
                child: Container(
                  width: 58,
                  height: 58,
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: surface,
                    shape: BoxShape.circle,
                  ),
                  child: Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      color: KhataColors.brandIndigo,
                      shape: BoxShape.circle,
                    ),
                    child: hasLogo
                        ? Image.file(File(logoPath), fit: BoxFit.cover)
                        : const Icon(
                            Icons.person_outline_rounded,
                            color: Colors.white,
                            size: 26,
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageRow {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  const _ManageRow({
    required this.icon,
    this.iconColor = KhataColors.brandIndigo,
    required this.title,
    this.trailingText,
    required this.onTap,
  });
}

class _ManageGroupCard extends StatelessWidget {
  final List<_ManageRow> items;
  const _ManageGroupCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 58,
                color: Theme.of(context).dividerColor.withOpacity(0.18),
              ),
            ListTile(
              onTap: items[i].onTap,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 1,
              ),
              leading: Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: isDark
                      ? items[i].iconColor.withOpacity(0.16)
                      : items[i].iconColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(items[i].icon, size: 19, color: items[i].iconColor),
              ),
              title: Text(
                items[i].title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (items[i].trailingText != null)
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        items[i].trailingText!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.chevron_right,
                    size: 19,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
