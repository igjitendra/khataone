import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style `Manage` screen — clean grouped feature cards.
/// 100% offline-first & unlocked (no login, no subscriptions).
class MoreHubScreen extends ConsumerWidget {
  const MoreHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final nicheId = ref.watch(businessNicheProvider).valueOrNull ?? 'grocery';
    final nicheInfo = findBusinessNiche(nicheId);
    final langCode = ref.watch(localeProvider);
    final langLabel = AppStrings.supportedLanguages
        .firstWhere(
          (l) => l.code == langCode,
          orElse: () => AppStrings.supportedLanguages.first,
        )
        .label;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
      children: [
        // Top Indigo Shop Card (Zero Login Local Shop Identity)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
            ),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: Colors.white.withOpacity(0.18),
                child: Icon(nicheInfo.icon, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      biz?.name ?? s.appName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${nicheInfo.label(s.isHi)} • ${s.offlineBadge}',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.82),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () => context.push('/settings'),
                icon: const Icon(Icons.edit_outlined, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Group 1: Shop, Businesses & Lock
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.storefront_outlined,
              title: s.isHi
                  ? 'दुकान सेटिंग्स (Shop settings)'
                  : 'Shop settings',
              onTap: () => context.push('/settings'),
            ),
            _ManageRow(
              icon: Icons.business_outlined,
              title: s.isHi ? 'व्यापार / दुकानें (Businesses)' : 'Businesses',
              onTap: () => context.push('/businesses'),
            ),
            _ManageRow(
              icon: Icons.playlist_add_check_rounded,
              title: s.isHi ? 'तैयार प्रोडक्ट कैटलॉग' : 'Ready product catalog',
              trailingText: nicheInfo.labelEn,
              onTap: () => context.push('/ready-list'),
            ),
            _ManageRow(
              icon: Icons.fingerprint_rounded,
              title: s.isHi ? 'ऐप लॉक / स्टाफ़ PIN' : 'App lock & Staff PINs',
              onTap: () => context.push('/staff-pins'),
            ),
            _ManageRow(
              icon: Icons.print_outlined,
              title: s.isHi ? 'हार्डवेयर व प्रिंटर' : 'Hardware & Printers',
              onTap: () => context.push('/printkit'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 2: Backup & Data
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.shield_outlined,
              iconColor: KhataColors.accentCoral,
              title: s.isHi ? 'बैकअप व रीस्टोर' : 'Backup & Restore',
              onTap: () => context.push('/settings'),
            ),
            _ManageRow(
              icon: Icons.table_view_outlined,
              title: s.isHi
                  ? 'CSV इम्पोर्ट / एक्सपोर्ट'
                  : 'Export & Import CSV',
              onTap: () => context.push('/csv-import'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 3: Books, Khata & Inventory
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.menu_book_outlined,
              title: s.isHi ? 'रोज़नामचा (Day Book)' : 'Day Book',
              onTap: () => context.push('/books'),
            ),
            _ManageRow(
              icon: Icons.people_outline,
              title: s.isHi ? 'उधार खाता / पार्टियाँ' : 'Parties & Khata',
              onTap: () => context.push('/khata'),
            ),
            _ManageRow(
              icon: Icons.description_outlined,
              title: s.isHi ? 'अनुमान व चालान' : 'Estimates & Challans',
              onTap: () => context.push('/documents'),
            ),
            _ManageRow(
              icon: Icons.local_shipping_outlined,
              title: s.isHi
                  ? 'डिस्ट्रीब्यूटर ऑर्डर (PO)'
                  : 'Order from distributor',
              onTap: () => context.push('/purchase-orders'),
            ),
            _ManageRow(
              icon: Icons.warehouse_outlined,
              title: s.isHi ? 'इन्वेंटरी व एक्सपायरी' : 'Inventory & Expiry',
              onTap: () => context.push('/stocktake'),
            ),
            _ManageRow(
              icon: Icons.bar_chart_rounded,
              title: s.isHi
                  ? 'टैक्स व GST रिपोर्ट्स'
                  : 'Reports (GST / HSN / ZATCA)',
              onTap: () => context.push('/tax-reports'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 4: Print Kit, Invoice Templates & Offers
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.palette_outlined,
              title: s.isHi
                  ? 'इनवॉइस टेम्पलेट्स (30 डिज़ाइन)'
                  : 'Invoice templates (30 looks)',
              onTap: () => context.push('/invoice-templates'),
            ),
            _ManageRow(
              icon: Icons.style_outlined,
              title: s.isHi ? 'शॉप प्रिंट किट (PrintKit)' : 'Shop print kit',
              onTap: () => context.push('/printkit'),
            ),
            _ManageRow(
              icon: Icons.local_offer_outlined,
              title: s.isHi
                  ? 'ऑफ़र व लॉयल्टी पॉइंट्स'
                  : 'Loyalty points & Offers',
              onTap: () => context.push('/offers'),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Group 5: Theme, Language & Setup Wizard
        _ManageGroupCard(
          items: [
            _ManageRow(
              icon: Icons.brightness_6_outlined,
              title: s.isHi ? 'थीम (Theme)' : 'Theme',
              trailingText: isDark
                  ? (s.isHi ? 'डार्क' : 'Dark')
                  : (s.isHi ? 'लाइट' : 'Light'),
              onTap: () {
                final cur = ref.read(themeModeProvider);
                ref.read(themeModeProvider.notifier).state =
                    cur == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
              },
            ),
            _ManageRow(
              icon: Icons.translate,
              title: s.isHi ? 'भाषा (Language)' : 'Language',
              trailingText: langLabel,
              onTap: () => _pickLanguage(context, ref, langCode),
            ),
            _ManageRow(
              icon: Icons.auto_fix_high_outlined,
              title: s.isHi ? 'सेटअप विज़ार्ड फिर चलाएँ' : 'Shop Setup Wizard',
              onTap: () => context.push('/onboarding'),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            'KhataOne • v1.0.0 (100% Offline)',
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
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
                    Text(
                      items[i].trailingText!,
                      style: TextStyle(
                        fontSize: 13,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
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
