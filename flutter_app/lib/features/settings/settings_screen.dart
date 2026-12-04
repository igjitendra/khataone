import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/invoice_templates.dart';
import '../../core/i18n/app_strings.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style `< Shop settings` 3-Group Hub (100% Free & Offline).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  String _taxSummary(TaxMode mode) {
    return switch (mode) {
      TaxMode.none => 'Off',
      TaxMode.indiaGst => 'GST',
      TaxMode.uaeVat => 'VAT',
      TaxMode.saudiZatca => 'ZATCA',
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final bizAsync = ref.watch(businessProvider);
    final tplAsync = ref.watch(invoiceTemplateProvider);
    final cartBillMode = ref.watch(cartProvider).billMode;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final canvasBg = isDark ? KhataColors.darkBg : const Color(0xFFF5F6FA);

    return Scaffold(
      backgroundColor: canvasBg,
      appBar: AppBar(
        backgroundColor: canvasBg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 0,
        title: Text(
          s.isHi ? 'दुकान सेटिंग्स' : 'Shop settings',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
        ),
      ),
      body: bizAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (biz) {
          final cfg = tplAsync.valueOrNull ?? const InvoiceTemplateConfig();
          final paperLabel = cfg.paperSize.toUpperCase();
          final billingLabel = cartBillMode == 'invoice' ? 'Invoice' : 'Retail';

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              // Group 1: Business profile, Tax, Billing, Payment options
              _SettingsGroupCard(
                isDark: isDark,
                children: [
                  _SettingsRowTile(
                    icon: Icons.storefront_outlined,
                    title: s.isHi ? 'बिज़नेस प्रोफ़ाइल' : 'Business profile',
                    trailingText: biz.name,
                    onTap: () => context.push('/profile'),
                  ),
                  _SettingsRowTile(
                    icon: Icons.percent_rounded,
                    title: s.isHi ? 'टैक्स (Tax)' : 'Tax',
                    trailingText: _taxSummary(biz.taxMode),
                    onTap: () => _showTaxSheet(context, ref, biz),
                  ),
                  _SettingsRowTile(
                    icon: Icons.shopping_cart_outlined,
                    title: s.isHi ? 'बिलिंग (Billing)' : 'Billing',
                    trailingText: billingLabel,
                    onTap: () => _showBillingSheet(context, ref, cartBillMode),
                  ),
                  _SettingsRowTile(
                    icon: Icons.credit_card_outlined,
                    title: s.isHi ? 'पेमेंट विकल्प' : 'Payment options',
                    showDivider: false,
                    onTap: () => _showPaymentOptionsSheet(context, ref, biz),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Group 2: Invoice details, Invoice template, Custom fields, Price lists
              _SettingsGroupCard(
                isDark: isDark,
                children: [
                  _SettingsRowTile(
                    icon: Icons.description_outlined,
                    title: s.isHi ? 'इनवॉइस विवरण' : 'Invoice details',
                    onTap: () => _showInvoiceDetailsSheet(context, ref, cfg),
                  ),
                  _SettingsRowTile(
                    icon: Icons.grid_view_outlined,
                    title: s.isHi ? 'इनवॉइस टेम्पलेट' : 'Invoice template',
                    trailingText: paperLabel,
                    onTap: () => context.push('/invoice-templates'),
                  ),
                  _SettingsRowTile(
                    icon: Icons.playlist_add_outlined,
                    title: s.isHi ? 'कस्टम फ़ील्ड्स' : 'Custom fields',
                    onTap: () => _showCustomFieldsSheet(context, ref, biz),
                  ),
                  _SettingsRowTile(
                    icon: Icons.sell_outlined,
                    title: s.isHi ? 'प्राइस लिस्ट' : 'Price lists',
                    showDivider: false,
                    onTap: () => context.push('/set-prices'),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Group 3: Receipt, Auto WhatsApp (all 100% Free & Unlocked)
              _SettingsGroupCard(
                isDark: isDark,
                children: [
                  _SettingsRowTile(
                    icon: Icons.receipt_long_outlined,
                    title: s.isHi ? 'थर्मल रसीद (Receipt)' : 'Receipt',
                    trailingText: cfg.isThermalPaper ? paperLabel : null,
                    onTap: () => _showReceiptSheet(context, ref, cfg),
                  ),
                  _SettingsRowTile(
                    icon: Icons.chat_bubble_outline_rounded,
                    title: s.isHi ? 'ऑटो WhatsApp शेयर' : 'Auto WhatsApp',
                    showDivider: false,
                    onTap: () => _showAutoWhatsappSheet(context, ref, biz),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Backup & Data Shortcut Group
              _SettingsGroupCard(
                isDark: isDark,
                children: [
                  _SettingsRowTile(
                    icon: Icons.cloud_done_outlined,
                    title: s.backupRestore,
                    onTap: () => context.push('/backup'),
                  ),
                  _SettingsRowTile(
                    icon: Icons.auto_fix_high_outlined,
                    title: s.isHi
                        ? 'सेटअप विज़ार्ड फिर चलाएँ'
                        : 'Re-run Setup Wizard',
                    showDivider: false,
                    onTap: () => context.push('/onboarding'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showTaxSheet(
    BuildContext context,
    WidgetRef ref,
    BusinessProfile biz,
  ) async {
    var mode = biz.taxMode;
    final gstCtrl = TextEditingController(text: biz.gstin);
    final stateCtrl = TextEditingController(text: biz.stateCode);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tax Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TaxMode>(
                value: mode,
                decoration: const InputDecoration(labelText: 'Tax Regime'),
                items: const [
                  DropdownMenuItem(
                    value: TaxMode.none,
                    child: Text('Off (No Tax)'),
                  ),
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
                ],
                onChanged: (v) => setSheet(() => mode = v ?? TaxMode.none),
              ),
              if (mode != TaxMode.none) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: gstCtrl,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(
                    labelText: 'GSTIN / VAT ID',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: stateCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Home State Code (e.g. 27)',
                  ),
                ),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await ref
                      .read(businessProvider.notifier)
                      .updateProfile(
                        biz.copyWith(
                          taxMode: mode,
                          gstin: gstCtrl.text.trim().toUpperCase(),
                          stateCode: stateCtrl.text.trim().isEmpty
                              ? '27'
                              : stateCtrl.text.trim(),
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Tax Settings'),
              ),
            ],
          ),
        ),
      ),
    );
    gstCtrl.dispose();
    stateCtrl.dispose();
  }

  Future<void> _showBillingSheet(
    BuildContext context,
    WidgetRef ref,
    String currentBillMode,
  ) async {
    var billMode = currentBillMode;
    var langCode = ref.read(localeProvider);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Billing Preferences',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              const Text(
                'Default POS Billing Mode',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'retail', label: Text('Retail')),
                  ButtonSegment(value: 'invoice', label: Text('Invoice')),
                ],
                selected: {billMode},
                onSelectionChanged: (v) {
                  setSheet(() => billMode = v.first);
                  ref.read(cartProvider.notifier).setBillMode(v.first);
                },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: langCode,
                decoration: const InputDecoration(labelText: 'App Language'),
                items: [
                  for (final l in AppStrings.supportedLanguages)
                    DropdownMenuItem(value: l.code, child: Text(l.label)),
                ],
                onChanged: (v) {
                  if (v == null) return;
                  setSheet(() => langCode = v);
                  setAppLocale(ref, v);
                },
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/ready-list');
                },
                icon: const Icon(Icons.playlist_add_check_rounded),
                label: const Text('Add Items from Ready Catalogs'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showPaymentOptionsSheet(
    BuildContext context,
    WidgetRef ref,
    BusinessProfile biz,
  ) async {
    final upiCtrl = TextEditingController(text: biz.upiId);
    final bankHolderCtrl = TextEditingController(text: biz.bankHolder);
    final bankNameCtrl = TextEditingController(text: biz.bankName);
    final bankAccCtrl = TextEditingController(text: biz.bankAccountNo);
    final bankIfscCtrl = TextEditingController(text: biz.bankIfsc);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          18,
          4,
          18,
          20 + MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Payment Options & UPI QR',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: upiCtrl,
                decoration: const InputDecoration(
                  labelText: 'UPI ID (for QR Pay on receipts)',
                  hintText: 'myshop@okaxis',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bankHolderCtrl,
                decoration: const InputDecoration(
                  labelText: 'Bank Account Holder Name',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: bankNameCtrl,
                decoration: const InputDecoration(labelText: 'Bank Name'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: TextField(
                      controller: bankAccCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Account No',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: bankIfscCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(labelText: 'IFSC Code'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () async {
                  await ref
                      .read(businessProvider.notifier)
                      .updateProfile(
                        biz.copyWith(
                          upiId: upiCtrl.text.trim(),
                          bankHolder: bankHolderCtrl.text.trim(),
                          bankName: bankNameCtrl.text.trim(),
                          bankAccountNo: bankAccCtrl.text.trim(),
                          bankIfsc: bankIfscCtrl.text.trim().toUpperCase(),
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Payment Options'),
              ),
            ],
          ),
        ),
      ),
    );
    upiCtrl.dispose();
    bankHolderCtrl.dispose();
    bankNameCtrl.dispose();
    bankAccCtrl.dispose();
    bankIfscCtrl.dispose();
  }

  Future<void> _showInvoiceDetailsSheet(
    BuildContext context,
    WidgetRef ref,
    InvoiceTemplateConfig cfg,
  ) async {
    var draft = cfg;
    final footerCtrl = TextEditingController(text: cfg.footerNote);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Invoice Details',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  title: const Text('Show GSTIN / Tax ID'),
                  value: draft.showGstin,
                  onChanged: (v) =>
                      setSheet(() => draft = draft.copyWith(showGstin: v)),
                ),
                SwitchListTile(
                  title: const Text('Show HSN Code Column'),
                  value: draft.showHsn,
                  onChanged: (v) =>
                      setSheet(() => draft = draft.copyWith(showHsn: v)),
                ),
                SwitchListTile(
                  title: const Text('Show Tax Breakup'),
                  value: draft.showTaxBreakup,
                  onChanged: (v) =>
                      setSheet(() => draft = draft.copyWith(showTaxBreakup: v)),
                ),
                SwitchListTile(
                  title: const Text('Show UPI Payment QR'),
                  value: draft.showUpiQr,
                  onChanged: (v) =>
                      setSheet(() => draft = draft.copyWith(showUpiQr: v)),
                ),
                SwitchListTile(
                  title: const Text('Show Signature Block'),
                  value: draft.showSignature,
                  onChanged: (v) =>
                      setSheet(() => draft = draft.copyWith(showSignature: v)),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: footerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Invoice Footer Note',
                    hintText: 'Thank you! Please visit again.',
                  ),
                ),
                const SizedBox(height: 14),
                FilledButton(
                  onPressed: () async {
                    final note = footerCtrl.text.trim();
                    await ref
                        .read(invoiceTemplateProvider.notifier)
                        .saveConfig(
                          draft.copyWith(
                            footerNote: note.isEmpty
                                ? 'Thank you! Please visit again.'
                                : note,
                          ),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Invoice Details'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    footerCtrl.dispose();
  }

  Future<void> _showCustomFieldsSheet(
    BuildContext context,
    WidgetRef ref,
    BusinessProfile biz,
  ) async {
    final db = ref.read(khataDbProvider);
    final key = 'custom_invoice_fields_${biz.id}';
    final raw = await db.getKv(key);
    final fields = <String>[
      if (raw != null && raw.isNotEmpty)
        ...(jsonDecode(raw) as List<dynamic>).map((e) => e.toString()),
    ];
    final addCtrl = TextEditingController();

    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Custom Invoice Fields',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Add custom fields like Vehicle No., PO No., E-Way Bill No., or Salesperson.',
                style: TextStyle(fontSize: 12.5, color: KhataColors.mutedSlate),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: addCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Field label',
                        hintText: 'e.g. Vehicle No.',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: () {
                      final txt = addCtrl.text.trim();
                      if (txt.isEmpty || fields.contains(txt)) return;
                      setSheet(() {
                        fields.add(txt);
                        addCtrl.clear();
                      });
                    },
                    child: const Text('Add'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (fields.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    'No custom fields added yet.',
                    style: TextStyle(color: KhataColors.mutedSlate),
                  ),
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final f in fields)
                      Chip(
                        label: Text(f),
                        onDeleted: () => setSheet(() => fields.remove(f)),
                      ),
                  ],
                ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  await db.setKv(key, jsonEncode(fields));
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save Custom Fields'),
              ),
            ],
          ),
        ),
      ),
    );
    addCtrl.dispose();
  }

  Future<void> _showReceiptSheet(
    BuildContext context,
    WidgetRef ref,
    InvoiceTemplateConfig cfg,
  ) async {
    var width = cfg.paperSize == '58mm' ? '58mm' : '80mm';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Thermal Receipt Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 12),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: '58mm',
                    label: Text('58 mm Pocket Roll'),
                  ),
                  ButtonSegment(value: '80mm', label: Text('80 mm POS Roll')),
                ],
                selected: {width},
                onSelectionChanged: (v) => setSheet(() => width = v.first),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  context.push('/hardware');
                },
                icon: const Icon(Icons.print_outlined),
                label: const Text('Configure Thermal Printer (LAN / USB)'),
              ),
              const SizedBox(height: 10),
              FilledButton(
                onPressed: () async {
                  await ref
                      .read(invoiceTemplateProvider.notifier)
                      .saveConfig(
                        cfg.copyWith(
                          paperSize: width,
                          layout: width == '58mm'
                              ? InvoiceLayoutStyle.thermal58mm
                              : InvoiceLayoutStyle.thermal80mm,
                        ),
                      );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: Text('Set $width Thermal Roll Default'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showAutoWhatsappSheet(
    BuildContext context,
    WidgetRef ref,
    BusinessProfile biz,
  ) async {
    final db = ref.read(khataDbProvider);
    final key = 'auto_whatsapp_${biz.id}';
    final raw = await db.getKv(key);
    var enabled = false;
    var template =
        'Thank you for shopping at ${biz.name}! Here is your bill summary.';
    if (raw != null && raw.isNotEmpty) {
      try {
        final m = jsonDecode(raw) as Map<String, dynamic>;
        enabled = (m['enabled'] as bool?) ?? false;
        template = (m['template'] as String?) ?? template;
      } catch (_) {}
    }
    final msgCtrl = TextEditingController(text: template);
    if (!context.mounted) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            4,
            18,
            20 + MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Auto WhatsApp Receipt Share',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Offer instant WhatsApp share after billing'),
                value: enabled,
                onChanged: (v) => setSheet(() => enabled = v),
              ),
              TextField(
                controller: msgCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Default Greeting Message',
                ),
              ),
              const SizedBox(height: 14),
              FilledButton(
                onPressed: () async {
                  await db.setKv(
                    key,
                    jsonEncode({
                      'enabled': enabled,
                      'template': msgCtrl.text.trim(),
                    }),
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save WhatsApp Settings'),
              ),
            ],
          ),
        ),
      ),
    );
    msgCtrl.dispose();
  }
}

class _SettingsGroupCard extends StatelessWidget {
  final bool isDark;
  final List<Widget> children;

  const _SettingsGroupCard({required this.isDark, required this.children});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? KhataColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? KhataColors.darkBorder : const Color(0xFFE9ECF4),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsRowTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailingText;
  final bool showDivider;
  final VoidCallback onTap;

  const _SettingsRowTile({
    required this.icon,
    required this.title,
    this.trailingText,
    this.showDivider = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: KhataColors.softIndigo(isDark),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: KhataColors.brandIndigo, size: 19),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailingText != null && trailingText!.isNotEmpty) ...[
                  Text(
                    trailingText!,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: isDark
                          ? KhataColors.mutedSlate
                          : const Color(0xFF7B8296),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  color: isDark
                      ? KhataColors.mutedSlate
                      : const Color(0xFF9CA3B8),
                ),
              ],
            ),
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            indent: 66,
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : const Color(0xFFF1F2F7),
          ),
      ],
    );
  }
}
