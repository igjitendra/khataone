import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

Future<void> showAccountEditSheet(BuildContext context, WidgetRef ref) async {
  final s = ref.read(stringsProvider);
  final account =
      ref.read(accountProfileProvider).valueOrNull ?? const AccountProfile();
  final biz = ref.read(businessProvider).valueOrNull;

  final nameCtrl = TextEditingController(
    text: account.name.isEmpty ? 'Account' : account.name,
  );
  final emailCtrl = TextEditingController(
    text: account.email.isNotEmpty ? account.email : (biz?.email ?? ''),
  );
  final phoneCtrl = TextEditingController(
    text: account.phone.isNotEmpty ? account.phone : (biz?.phone ?? ''),
  );

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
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
          Text(
            s.isHi ? 'प्रोफ़ाइल / अकाउंट संपादित करें' : 'Edit Local Account',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            s.isHi
                ? '100% ऑफ़लाइन प्रोफ़ाइल — आपका डेटा केवल इसी डिवाइस पर रहता है।'
                : '100% offline local identity — stored only on this device.',
            style: const TextStyle(fontSize: 12, color: KhataColors.mutedSlate),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: nameCtrl,
            decoration: InputDecoration(
              labelText: s.isHi
                  ? 'नाम / अकाउंट शीर्षक'
                  : 'Account / Owner Name',
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: emailCtrl,
            keyboardType: TextInputType.emailAddress,
            decoration: InputDecoration(
              labelText: s.isHi ? 'ईमेल (वैकल्पिक)' : 'Email (Optional)',
              hintText: 'owner@myshop.com',
              prefixIcon: const Icon(Icons.email_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: s.isHi ? 'फ़ोन नंबर (वैकल्पिक)' : 'Phone (Optional)',
              prefixIcon: const Icon(Icons.phone_outlined),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(ctx);
                    context.push('/businesses');
                  },
                  icon: const Icon(Icons.swap_horiz_rounded),
                  label: Text(s.isHi ? 'दुकान बदलें' : 'Switch Shop'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                  ),
                  onPressed: () async {
                    final next = AccountProfile(
                      name: nameCtrl.text.trim().isEmpty
                          ? 'Account'
                          : nameCtrl.text.trim(),
                      email: emailCtrl.text.trim(),
                      phone: phoneCtrl.text.trim(),
                    );
                    await ref.read(accountProfileProvider.notifier).save(next);
                    if (biz != null) {
                      await ref
                          .read(businessProvider.notifier)
                          .updateProfile(
                            biz.copyWith(
                              email: next.email.isNotEmpty
                                  ? next.email
                                  : biz.email,
                              phone: next.phone.isNotEmpty
                                  ? next.phone
                                  : biz.phone,
                            ),
                          );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            s.isHi
                                ? 'प्रोफ़ाइल सेव हो गई'
                                : 'Account saved locally',
                          ),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.check),
                  label: Text(s.isHi ? 'सेव करें' : 'Save'),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final planAsync = ref.watch(planSettingsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'प्लान व ऐड-ऑन (Subscription)' : 'Subscription & Add-ons',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: planAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (plan) {
          final plans = [
            (
              id: 'free',
              title: 'Free plan',
              badge: s.isHi ? 'बेसिक POS' : 'Starter POS',
              price: '₹0 / Forever',
              features: const [
                'Unlimited offline billing & thermal PDF',
                'Product catalog & barcode scanning',
                'Customer & supplier Khata',
              ],
            ),
            (
              id: 'silver',
              title: 'Silver plan',
              badge: s.isHi ? 'स्टोर पैक' : 'Growing Store',
              price: 'Unlocked Offline',
              features: const [
                'Multi-business local workspaces',
                'Purchase orders & stocktake audit',
                'Day Book & Cash/Bank ledger',
              ],
            ),
            (
              id: 'pro',
              title: 'Pro plan',
              badge: s.isHi ? 'व्यापार प्रो' : 'Business Pro',
              price: 'Unlocked Offline',
              features: const [
                'Staff management, PIN lock & attendance',
                'GST / HSN / ZATCA tax reports',
                'Offers, loyalty points & online catalog',
              ],
            ),
            (
              id: 'enterprise',
              title: 'Enterprise plan',
              badge: s.isHi ? 'सभी फीचर्स' : 'Full Suite',
              price: 'Unlocked Offline',
              features: const [
                'All Pro features + Multi-device LAN sync',
                'Batch barcode label printing & Store Connect',
                'Zero login, zero ads, 100% local privacy',
              ],
            ),
          ];

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
                  ),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.workspace_premium_rounded,
                        color: Color(0xFFFFD166),
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isHi
                                ? '100% ऑफ़लाइन • सभी फीचर्स अनलॉक'
                                : 'All Features Unlocked Offline',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 15.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            s.isHi
                                ? 'कोई पेमेंट या लॉगिन आवश्यक नहीं — अपनी पसंद का प्लान बैज चुनें।'
                                : 'No paywall or login needed. Choose any plan badge for your shop.',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.84),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text(
                s.isHi ? 'प्लान चुनें' : 'Select Plan Tier',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              for (final p in plans) ...[
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(
                      color: plan.planId == p.id
                          ? KhataColors.brandIndigo
                          : (isDark
                                ? KhataColors.darkBorder
                                : KhataColors.lightBorder),
                      width: plan.planId == p.id ? 1.8 : 1.0,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => ref
                        .read(planSettingsProvider.notifier)
                        .save(plan.copyWith(planId: p.id)),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  p.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: plan.planId == p.id
                                      ? KhataColors.emerald.withOpacity(0.14)
                                      : KhataColors.softIndigo(isDark),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  plan.planId == p.id
                                      ? (s.isHi ? 'सक्रिय' : 'Active')
                                      : p.price,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: plan.planId == p.id
                                        ? KhataColors.emerald
                                        : KhataColors.brandIndigo,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          for (final feat in p.features)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 15,
                                    color: KhataColors.emerald,
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: Text(
                                      feat,
                                      style: const TextStyle(fontSize: 12.5),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              const SizedBox(height: 10),
              Text(
                s.isHi ? 'ऐड-ऑन मॉड्यूल (Add-ons)' : 'Unlocked Add-ons',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.print_outlined,
                        color: KhataColors.brandIndigo,
                      ),
                      title: const Text(
                        'Print labels',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Batch A4 & thermal barcode/MRP label sheets',
                      ),
                      value: plan.printLabelsAddon,
                      onChanged: (v) => ref
                          .read(planSettingsProvider.notifier)
                          .save(plan.copyWith(printLabelsAddon: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(
                        Icons.electrical_services_outlined,
                        color: KhataColors.brandIndigo,
                      ),
                      title: const Text(
                        'Store Connect',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Import from WooCommerce, Shopify & Google Sheets',
                      ),
                      value: plan.storeConnectAddon,
                      onChanged: (v) => ref
                          .read(planSettingsProvider.notifier)
                          .save(plan.copyWith(storeConnectAddon: v)),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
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
