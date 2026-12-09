import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../products/product_icons.dart';
import 'cart_invoice_composer.dart';

/// Full-page Khazana-style Cart Screen (`/cart`) matching Screenshots 9, 10 & 11.
class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return const Scaffold(
      body: SafeArea(child: CartCheckoutPanel(isEmbedded: false)),
    );
  }
}

/// Full POS Cart, Wholesale Tiers, Active Offers, Tax Split, Customer Selection,
/// Pay Later Customer Prompt, & Thermal/PDF Receipt Generator.
class CartCheckoutPanel extends ConsumerStatefulWidget {
  final bool isEmbedded;
  const CartCheckoutPanel({super.key, required this.isEmbedded});

  @override
  ConsumerState<CartCheckoutPanel> createState() => _CartCheckoutPanelState();
}

class _CartCheckoutPanelState extends ConsumerState<CartCheckoutPanel> {
  final _quickAddCtrl = TextEditingController();
  String _paymentMode = 'cash';
  double _splitDueAmount = 0.0;
  bool _saving = false;

  @override
  void dispose() {
    _quickAddCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCustomerPicker(
    List<PartyAccount> customers,
    bool isHi,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final picked = await showModalBottomSheet<PartyAccount?>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        String q = '';
        final symbol =
            ref.read(businessProvider).valueOrNull?.currencySymbol ?? '₹';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = customers
                .where(
                  (c) =>
                      q.isEmpty ||
                      c.name.toLowerCase().contains(q) ||
                      c.phone.toLowerCase().contains(q),
                )
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.72,
              maxChildSize: 0.92,
              builder: (_, scrollCtrl) => Column(
                children: [
                  const SizedBox(height: 10),
                  Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 12, 12, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isHi ? 'ग्राहक चुनें' : 'Select customer',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (ref.read(cartProvider).selectedCustomer != null)
                          TextButton(
                            onPressed: () {
                              ref
                                  .read(cartProvider.notifier)
                                  .selectCustomer(null);
                              Navigator.pop(ctx);
                            },
                            child: Text(isHi ? 'हटाएँ' : 'Walk-in'),
                          ),
                        IconButton.filledTonal(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close, size: 18),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: TextField(
                      onChanged: (v) =>
                          setModalState(() => q = v.trim().toLowerCase()),
                      decoration: InputDecoration(
                        hintText: isHi
                            ? 'नाम या मोबाइल से खोजें'
                            : 'Search name or phone',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                    child: SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: KhataColors.softIndigo(isDark),
                          foregroundColor: KhataColors.brandIndigo,
                          side: BorderSide(
                            color: KhataColors.brandIndigo.withOpacity(0.25),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () async {
                          final created = await _showQuickAddCustomerDialog(
                            context,
                            isHi,
                          );
                          if (created != null && ctx.mounted) {
                            Navigator.pop(ctx, created);
                          }
                        },
                        icon: const Icon(Icons.person_add_outlined, size: 18),
                        label: Text(
                          isHi ? '+ नया ग्राहक जोड़ें' : '+ New customer',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              isHi
                                  ? 'कोई ग्राहक नहीं मिला'
                                  : 'No customers found',
                              style: const TextStyle(
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 8),
                            itemBuilder: (_, idx) {
                              final c = filtered[idx];
                              return ListTile(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                tileColor: isDark
                                    ? KhataColors.darkCard
                                    : KhataColors.lightBg,
                                leading: CircleAvatar(
                                  backgroundColor: KhataColors.softEmerald(
                                    isDark,
                                  ),
                                  child: Text(
                                    c.name.isNotEmpty
                                        ? c.name[0].toUpperCase()
                                        : 'C',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: KhataColors.emerald,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  c.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                subtitle: Text(
                                  c.phone.isEmpty ? 'Customer' : c.phone,
                                ),
                                trailing: c.balance.abs() > 0.01
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        decoration: BoxDecoration(
                                          color: c.balance > 0
                                              ? KhataColors.softCoral(isDark)
                                              : KhataColors.softEmerald(isDark),
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                        ),
                                        child: Text(
                                          '$symbol${c.balance.abs().toStringAsFixed(0)}',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w800,
                                            color: c.balance > 0
                                                ? KhataColors.danger
                                                : KhataColors.emerald,
                                          ),
                                        ),
                                      )
                                    : null,
                                onTap: () => Navigator.pop(ctx, c),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (picked != null) {
      ref.read(cartProvider.notifier).selectCustomer(picked);
    }
  }

  Future<bool> _promptPayLaterCustomer(
    List<PartyAccount> customers,
    bool isHi,
  ) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final choose = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: KhataColors.softIndigo(isDark),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.info_outline,
                    color: KhataColors.brandIndigo,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isHi ? 'यह किसके लिए है?' : 'Who is this for?',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isHi
                            ? 'उधार (Pay Later) के लिए ग्राहक चुनना ज़रूरी है ताकि रकम उनके खाते में जुड़ सके।'
                            : 'Pay Later needs a customer so the amount is added to their dues.',
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.4,
                          color: isDark
                              ? KhataColors.navInactive
                              : KhataColors.mutedSlate,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                  shape: const StadiumBorder(),
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  isHi ? 'ग्राहक चुनें' : 'Choose customer',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  shape: const StadiumBorder(),
                  side: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(
                  isHi ? 'रद्द करें' : 'Cancel',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (choose == true && mounted) {
      await _showCustomerPicker(customers, isHi);
      return ref.read(cartProvider).selectedCustomer != null;
    }
    return false;
  }

  Future<PartyAccount?> _showQuickAddCustomerDialog(
    BuildContext context,
    bool isHi,
  ) async {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isHi ? 'नया ग्राहक' : 'New customer'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: isHi ? 'ग्राहक का नाम *' : 'Customer name *',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                labelText: isHi ? 'मोबाइल नंबर' : 'Phone number',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(isHi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (nameCtrl.text.trim().isEmpty) return;
              Navigator.pop(ctx, true);
            },
            child: Text(isHi ? 'सेव करें' : 'Save customer'),
          ),
        ],
      ),
    );
    if (ok != true) return null;

    final biz = await ref.read(businessProvider.future);
    final draft = PartyAccount(
      id: '',
      businessId: biz.id,
      kind: 'customer',
      name: nameCtrl.text.trim(),
      phone: phoneCtrl.text.trim(),
    );
    final savedId = await ref.read(khataDbProvider).saveParty(draft);
    ref.invalidate(partiesProvider);
    return PartyAccount(
      id: savedId,
      businessId: biz.id,
      kind: 'customer',
      name: draft.name,
      phone: draft.phone,
    );
  }

  Future<void> _showHeldBillsSheet(String symbol, bool isHi) async {
    final heldList = ref.read(heldCartsProvider);
    if (heldList.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: ListView.separated(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
          itemCount: heldList.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, idx) {
            final h = heldList[idx];
            return Card(
              child: ListTile(
                title: Text(
                  '${h.cart.lines.length} items • $symbol${h.totalAmount.toStringAsFixed(2)}',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(h.cart.selectedCustomer?.name ?? 'Walk-in'),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.delete_outline,
                    color: KhataColors.danger,
                  ),
                  onPressed: () {
                    ref.read(heldCartsProvider.notifier).removeHeld(h.id);
                    Navigator.pop(ctx);
                  },
                ),
                onTap: () {
                  ref.read(cartProvider.notifier).restoreCart(h.cart);
                  ref.read(heldCartsProvider.notifier).removeHeld(h.id);
                  Navigator.pop(ctx);
                },
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showAdditionalChargeSheet(String symbol, bool isHi) async {
    final presets = [
      (
        label: isHi ? 'डिलीवरी चार्ज' : 'Delivery charges',
        icon: Icons.local_shipping_outlined,
      ),
      (
        label: isHi ? 'पैकिंग चार्ज' : 'Packing charges',
        icon: Icons.inventory_2_outlined,
      ),
      (label: isHi ? 'इंस्टॉलेशन' : 'Installation', icon: Icons.build_outlined),
      (label: isHi ? 'अन्य चार्ज' : 'Other charges', icon: Icons.add),
    ];
    String selectedPreset = presets.first.label;
    final nameCtrl = TextEditingController(text: selectedPreset);
    final amountCtrl = TextEditingController();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final parsedAmt = double.tryParse(amountCtrl.text.trim()) ?? 0.0;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              12,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isHi ? 'अतिरिक्त शुल्क (Charge)' : 'Additional charge',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  childAspectRatio: 3.1,
                  children: [
                    for (final pr in presets)
                      Material(
                        color: selectedPreset == pr.label
                            ? KhataColors.softIndigo(isDark)
                            : (isDark ? KhataColors.darkCard : Colors.white),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          onTap: () {
                            setModalState(() {
                              selectedPreset = pr.label;
                              nameCtrl.text = pr.label;
                            });
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selectedPreset == pr.label
                                    ? KhataColors.brandIndigo
                                    : (isDark
                                          ? KhataColors.darkBorder
                                          : KhataColors.lightBorder),
                                width: selectedPreset == pr.label ? 1.6 : 1.0,
                              ),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: selectedPreset == pr.label
                                      ? KhataColors.brandIndigo
                                      : KhataColors.softIndigo(isDark),
                                  child: Icon(
                                    pr.icon,
                                    size: 15,
                                    color: selectedPreset == pr.label
                                        ? Colors.white
                                        : KhataColors.brandIndigo,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    pr.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: selectedPreset == pr.label
                                          ? KhataColors.brandIndigo
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  isHi ? 'बिल पर नाम' : 'Name on the bill',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    hintText: isHi
                        ? 'जैसे Delivery charges'
                        : 'Delivery charges',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  isHi ? 'राशि (Amount)' : 'Amount',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: amountCtrl,
                  autofocus: true,
                  onChanged: (_) => setModalState(() {}),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    prefixText: '$symbol ',
                    hintText: '0',
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: parsedAmt <= 0
                        ? null
                        : () {
                            ref
                                .read(cartProvider.notifier)
                                .addExtraCharge(nameCtrl.text, parsedAmt);
                            Navigator.pop(ctx);
                          },
                    icon: const Icon(Icons.add_box_outlined, size: 18),
                    label: Text(
                      isHi ? 'चार्ज जोड़ें' : 'Add charge',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showBillDiscountDialog(
    CartTotals totals,
    String symbol,
    bool isHi,
  ) async {
    final curCart = ref.read(cartProvider);
    final preDiscTotal = (totals.grandTotal + curCart.billDiscount).clamp(
      0.0,
      double.infinity,
    );
    var isPercent = false;
    final ctrl = TextEditingController(
      text: curCart.billDiscount > 0
          ? curCart.billDiscount.toStringAsFixed(0)
          : '',
    );

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final isDark = Theme.of(ctx).brightness == Brightness.dark;
        final sheetBg = isDark ? KhataColors.darkSurface : Colors.white;
        return StatefulBuilder(
          builder: (ctx, setSheet) => Container(
            decoration: BoxDecoration(
              color: sheetBg,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(26),
              ),
            ),
            padding: EdgeInsets.fromLTRB(
              18,
              10,
              18,
              16 +
                  MediaQuery.of(ctx).viewInsets.bottom +
                  MediaQuery.of(ctx).padding.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : const Color(0xFFD5D9E4),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isHi ? 'बिल छूट (Bill discount)' : 'Bill discount',
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(ctx),
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withOpacity(0.1)
                              : const Color(0xFFEBEEF5),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.close_rounded, size: 19),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? KhataColors.darkCard : Colors.white,
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isDark
                          ? KhataColors.darkBorder
                          : KhataColors.lightBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CartSegPill(
                          label: symbol,
                          active: !isPercent,
                          onTap: () => setSheet(() => isPercent = false),
                        ),
                      ),
                      Expanded(
                        child: _CartSegPill(
                          label: '%',
                          active: isPercent,
                          onTap: () => setSheet(() => isPercent = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: ctrl,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    hintText: '0',
                    suffixText: isPercent ? '%' : symbol,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isHi
                      ? 'यह छूट सभी आइटम्स में बराबर बँटती है, इसलिए GST छूट के बाद की कीमत पर लगता है।'
                      : 'Spread over every item, so GST is charged on the price after the discount.',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: KhataColors.mutedSlate,
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () {
                      final raw = double.tryParse(ctrl.text.trim()) ?? 0.0;
                      final flatDisc = isPercent
                          ? (preDiscTotal * raw.clamp(0.0, 100.0) / 100.0)
                          : raw;
                      ref
                          .read(cartProvider.notifier)
                          .setBillDiscount(flatDisc.clamp(0.0, preDiscTotal));
                      Navigator.pop(ctx);
                    },
                    child: Text(
                      isHi ? 'लागू करें' : 'Apply',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
    ctrl.dispose();
  }

  Future<bool> _showSplitPaymentSheet(
    double total,
    String symbol,
    List<PartyAccount> customers,
    bool isHi,
  ) async {
    var mode1 = 'cash';
    var mode2 = 'upi';
    final amt1Ctrl = TextEditingController(
      text: (total / 2).toStringAsFixed(2),
    );
    var applied = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final a1 = (double.tryParse(amt1Ctrl.text.trim()) ?? 0.0).clamp(
            0.0,
            total,
          );
          final a2 = ((total - a1) * 100).round() / 100;
          return SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                18,
                4,
                18,
                18 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isHi ? 'स्प्लिट पेमेंट (Split)' : 'Split payment',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Total: $symbol${total.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: KhataColors.mutedSlate,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: DropdownButtonFormField<String>(
                          value: mode1,
                          decoration: const InputDecoration(
                            labelText: 'First mode',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'cash',
                              child: Text('Cash'),
                            ),
                            DropdownMenuItem(
                              value: 'upi',
                              child: Text('QR Pay'),
                            ),
                            DropdownMenuItem(
                              value: 'card',
                              child: Text('Card'),
                            ),
                            DropdownMenuItem(
                              value: 'transfer',
                              child: Text('Transfer'),
                            ),
                          ],
                          onChanged: (v) => setSheet(() => mode1 = v ?? 'cash'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: TextField(
                          controller: amt1Ctrl,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setSheet(() {}),
                          decoration: InputDecoration(
                            labelText: 'Amount ($symbol)',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: DropdownButtonFormField<String>(
                          value: mode2,
                          decoration: const InputDecoration(
                            labelText: 'Second mode',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'upi',
                              child: Text('QR Pay'),
                            ),
                            DropdownMenuItem(
                              value: 'cash',
                              child: Text('Cash'),
                            ),
                            DropdownMenuItem(
                              value: 'card',
                              child: Text('Card'),
                            ),
                            DropdownMenuItem(
                              value: 'transfer',
                              child: Text('Transfer'),
                            ),
                            DropdownMenuItem(
                              value: 'due',
                              child: Text('Pay Later'),
                            ),
                          ],
                          onChanged: (v) => setSheet(() => mode2 = v ?? 'upi'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 4,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: 'Balance ($symbol)',
                          ),
                          child: Text(
                            '$symbol${a2.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    onPressed: () async {
                      if (mode2 == 'due' &&
                          a2 > 0 &&
                          ref.read(cartProvider).selectedCustomer == null) {
                        final ok = await _promptPayLaterCustomer(
                          customers,
                          isHi,
                        );
                        if (!ok) return;
                      }
                      setState(() {
                        _paymentMode =
                            'split:$mode1=${a1.toStringAsFixed(2)},$mode2=${a2.toStringAsFixed(2)}';
                        _splitDueAmount = mode2 == 'due' ? a2 : 0.0;
                      });
                      applied = true;
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: Text(
                      isHi ? 'स्प्लिट लागू करें' : 'Apply split payment',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    amt1Ctrl.dispose();
    return applied;
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final allProducts = ref.watch(productsProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final customers = parties.where((p) => p.kind == 'customer').toList();
    final activeOffers = (ref.watch(offersProvider).valueOrNull ?? [])
        .where((o) => o.isActive)
        .toList();
    final heldBills = ref.watch(heldCartsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final quickQ = _quickAddCtrl.text.trim().toLowerCase();
    final quickMatches = quickQ.isEmpty
        ? const <ProductItem>[]
        : allProducts
              .where(
                (p) =>
                    p.sellPrice > 0 &&
                    (p.name.toLowerCase().contains(quickQ) ||
                        p.barcode.toLowerCase().contains(quickQ) ||
                        p.sku.toLowerCase().contains(quickQ)),
              )
              .take(4)
              .toList();

    return Column(
      children: [
        // Header: < Cart [count] + Held badge + Estimate/Challan + Red Trash button
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 10, 14, 8),
          child: Row(
            children: [
              if (!widget.isEmbedded)
                IconButton(
                  icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              if (widget.isEmbedded) const SizedBox(width: 8),
              Text(
                s.cart,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: KhataColors.softIndigo(isDark),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  '${cart.lines.length}',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? KhataColors.navIndigoLight
                        : KhataColors.brandIndigo,
                  ),
                ),
              ),
              if (heldBills.isNotEmpty) ...[
                const SizedBox(width: 6),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.pause_circle_outline, size: 15),
                  label: Text(
                    'Held (${heldBills.length})',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  onPressed: () => _showHeldBillsSheet(symbol, s.isHi),
                ),
              ],
              const Spacer(),
              Material(
                color: KhataColors.softIndigo(isDark),
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => showSaveAsEstimateSheet(
                    context: context,
                    ref: ref,
                    customers: customers,
                    onPickCustomer: () =>
                        _showCustomerPicker(customers, s.isHi),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.description_outlined,
                          size: 15,
                          color: isDark
                              ? KhataColors.navIndigoLight
                              : KhataColors.brandIndigo,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.isHi ? 'अनुमान' : 'Estimate',
                          style: TextStyle(
                            fontSize: 12.5,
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
              ),
              if (cart.lines.isNotEmpty) ...[
                const SizedBox(width: 8),
                Material(
                  color: KhataColors.softCoral(isDark),
                  shape: const CircleBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => ref.read(cartProvider.notifier).clear(),
                    child: const SizedBox(
                      width: 34,
                      height: 34,
                      child: Icon(
                        Icons.delete_outline,
                        size: 18,
                        color: KhataColors.danger,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),

        // Segmented Pill: Retail | Invoice (Screenshots 7 & 8)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? KhataColors.darkCard : Colors.white,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(
                color: isDark
                    ? KhataColors.darkBorder
                    : KhataColors.lightBorder,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _CartSegPill(
                    label: s.isHi ? 'रिटेल' : 'Retail',
                    active: cart.billMode == 'retail',
                    onTap: () =>
                        ref.read(cartProvider.notifier).setBillMode('retail'),
                  ),
                ),
                Expanded(
                  child: _CartSegPill(
                    label: s.isHi ? 'इनवॉइस (GST)' : 'Invoice',
                    active: cart.billMode == 'invoice',
                    onTap: () =>
                        ref.read(cartProvider.notifier).setBillMode('invoice'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),

        if (cart.billMode == 'invoice')
          Expanded(
            child: CartInvoiceComposer(
              paymentMode: _paymentMode,
              onPaymentModeChanged: (mode) =>
                  setState(() => _paymentMode = mode),
              onPickCustomer: () => _showCustomerPicker(customers, s.isHi),
              onAddCharge: () => _showAdditionalChargeSheet(symbol, s.isHi),
              onAddDiscount: () =>
                  _showBillDiscountDialog(totals, symbol, s.isHi),
              onSaveInvoice: () => _completeCheckout(printReceipt: false),
              saving: _saving,
              onTapLineDiscount: (line) =>
                  _showLineDiscountDialog(context, line, symbol),
            ),
          )
        else ...[
          // Quick Search Input ("Type item name or code")
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _quickAddCtrl,
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: s.isHi
                    ? 'आइटम का नाम या कोड लिखें'
                    : 'Type item name or code',
                prefixIcon: const Icon(Icons.search, size: 20),
                suffixIcon: _quickAddCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _quickAddCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
              ),
            ),
          ),
          if (quickMatches.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Card(
                child: Column(
                  children: [
                    for (final p in quickMatches)
                      ListTile(
                        dense: true,
                        leading: CategoryIconBadge(
                          category: p.category,
                          size: 34,
                          iconSize: 17,
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        trailing: Text(
                          '$symbol${p.sellPrice.toStringAsFixed(2)} +',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: KhataColors.brandIndigo,
                          ),
                        ),
                        onTap: () {
                          ref.read(cartProvider.notifier).addProduct(p);
                          _quickAddCtrl.clear();
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 10),

          // Scrollable Cart Body
          Expanded(
            child: cart.lines.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shopping_bag_outlined,
                          size: 46,
                          color: isDark
                              ? KhataColors.navInactive
                              : KhataColors.mutedSlate,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.emptyCart,
                          style: const TextStyle(color: KhataColors.mutedSlate),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: [
                      // Item Cards
                      for (int i = 0; i < cart.lines.length; i++) ...[
                        _CartLineCard(
                          line: cart.lines[i],
                          lineTotal: totals.lineTaxes[i].lineTotal,
                          symbol: symbol,
                          isDark: isDark,
                          onTapDiscount: () => _showLineDiscountDialog(
                            context,
                            cart.lines[i],
                            symbol,
                          ),
                          onDec: () => ref
                              .read(cartProvider.notifier)
                              .updateQty(
                                cart.lines[i].product.id,
                                cart.lines[i].qty - 1,
                              ),
                          onInc: () => ref
                              .read(cartProvider.notifier)
                              .updateQty(
                                cart.lines[i].product.id,
                                cart.lines[i].qty + 1,
                              ),
                          onRemove: () => ref
                              .read(cartProvider.notifier)
                              .updateQty(cart.lines[i].product.id, 0),
                          onTogglePack: () => ref
                              .read(cartProvider.notifier)
                              .togglePackMode(cart.lines[i].product.id),
                        ),
                        const SizedBox(height: 10),
                      ],

                      // Add Customer Row Card (Screenshot 9)
                      Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _showCustomerPicker(customers, s.isHi),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 14,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.person_add_alt_1_outlined,
                                  size: 20,
                                  color: isDark
                                      ? KhataColors.navIndigoLight
                                      : KhataColors.brandIndigo,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    cart.selectedCustomer?.name ??
                                        (s.isHi
                                            ? 'ग्राहक जोड़ें'
                                            : 'Add customer'),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                Text(
                                  cart.selectedCustomer == null
                                      ? (s.isHi ? 'वैकल्पिक' : 'Optional')
                                      : (cart.selectedCustomer!.phone.isEmpty
                                            ? 'Selected'
                                            : cart.selectedCustomer!.phone),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Subtotal + Tax + Add Discount Card (Screenshot 9)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            children: [
                              _SummaryRow(
                                s.subtotal,
                                '$symbol${totals.subtotal.toStringAsFixed(2)}',
                              ),
                              for (final ch in cart.extraCharges)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 2,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          ch.label,
                                          style: const TextStyle(
                                            fontSize: 13,
                                            color: KhataColors.mutedSlate,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '+$symbol${ch.amount.toStringAsFixed(2)}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      InkWell(
                                        onTap: () => ref
                                            .read(cartProvider.notifier)
                                            .removeExtraCharge(ch.id),
                                        child: const Icon(
                                          Icons.close,
                                          size: 16,
                                          color: KhataColors.danger,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (totals.discountTotal > 0)
                                _SummaryRow(
                                  s.discount,
                                  '-$symbol${totals.discountTotal.toStringAsFixed(2)}',
                                ),
                              if (totals.cgstTotal > 0) ...[
                                _SummaryRow(
                                  'CGST',
                                  '$symbol${totals.cgstTotal.toStringAsFixed(2)}',
                                ),
                                _SummaryRow(
                                  'SGST',
                                  '$symbol${totals.sgstTotal.toStringAsFixed(2)}',
                                ),
                              ],
                              if (totals.igstTotal > 0)
                                _SummaryRow(
                                  'IGST / Tax',
                                  '$symbol${totals.igstTotal.toStringAsFixed(2)}',
                                ),
                              if (totals.roundOff.abs() > 0.001)
                                _SummaryRow(
                                  s.roundOff,
                                  '$symbol${totals.roundOff.toStringAsFixed(2)}',
                                ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor: KhataColors.softIndigo(
                                          isDark,
                                        ),
                                        foregroundColor:
                                            KhataColors.brandIndigo,
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: () =>
                                          _showAdditionalChargeSheet(
                                            symbol,
                                            s.isHi,
                                          ),
                                      icon: const Icon(
                                        Icons.add_box_outlined,
                                        size: 16,
                                      ),
                                      label: Text(
                                        s.isHi ? 'चार्ज जोड़ें' : 'Add charge',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: FilledButton.tonalIcon(
                                      style: FilledButton.styleFrom(
                                        backgroundColor:
                                            KhataColors.softEmerald(isDark),
                                        foregroundColor: KhataColors.emerald,
                                        shape: const StadiumBorder(),
                                      ),
                                      onPressed: () => _showBillDiscountDialog(
                                        totals,
                                        symbol,
                                        s.isHi,
                                      ),
                                      icon: const Icon(
                                        Icons.percent_rounded,
                                        size: 16,
                                      ),
                                      label: Text(
                                        s.isHi ? 'छूट जोड़ें' : 'Add discount',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (activeOffers.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                SizedBox(
                                  height: 34,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      for (final o in activeOffers)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            right: 6,
                                          ),
                                          child: ActionChip(
                                            visualDensity:
                                                VisualDensity.compact,
                                            avatar: const Icon(
                                              Icons.local_offer,
                                              size: 14,
                                            ),
                                            label: Text(
                                              '${o.title} (${o.discountPct.toStringAsFixed(0)}%)',
                                              style: const TextStyle(
                                                fontSize: 11,
                                              ),
                                            ),
                                            onPressed: () {
                                              final preDisc =
                                                  totals.subtotal +
                                                  totals.taxTotal;
                                              if (preDisc < o.minBillAmount) {
                                                ScaffoldMessenger.of(
                                                  context,
                                                ).showSnackBar(
                                                  SnackBar(
                                                    content: Text(
                                                      'Requires min bill $symbol${o.minBillAmount.toStringAsFixed(0)}',
                                                    ),
                                                  ),
                                                );
                                                return;
                                              }
                                              final disc =
                                                  preDisc *
                                                  o.discountPct /
                                                  100.0;
                                              ref
                                                  .read(cartProvider.notifier)
                                                  .setBillDiscount(disc);
                                            },
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // Highlighted Total Card (Screenshot 9)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: KhataColors.softIndigo(isDark),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.isHi ? 'कुल राशि' : 'Total',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: isDark
                                        ? KhataColors.navIndigoLight
                                        : KhataColors.brandIndigo,
                                  ),
                                ),
                                Text(
                                  '${cart.lines.length} ${cart.lines.length == 1 ? 'line' : 'lines'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              '$symbol${totals.grandTotal.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                                color: isDark
                                    ? KhataColors.navIndigoLight
                                    : KhataColors.brandIndigo,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),

          // Bottom Payment Mode Chips + Hold/Print & Collect Button (Screenshots 9 & 10)
          if (cart.lines.isNotEmpty)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              decoration: BoxDecoration(
                color: isDark ? KhataColors.darkSurface : Colors.white,
                border: Border(
                  top: BorderSide(
                    color: isDark
                        ? KhataColors.darkBorder
                        : KhataColors.lightBorder,
                  ),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 40,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        for (final m in [
                          ('cash', s.cash, Icons.payments_outlined),
                          ('card', s.card, Icons.credit_card_outlined),
                          ('upi', 'QR Pay', Icons.qr_code_2_rounded),
                          (
                            'transfer',
                            s.isHi ? 'बैंक' : 'Transfer',
                            Icons.account_balance_outlined,
                          ),
                          (
                            'due',
                            s.isHi ? 'उधार' : 'Pay Later',
                            Icons.schedule,
                          ),
                          (
                            'split',
                            s.isHi ? 'स्प्लिट' : 'Split',
                            Icons.call_split_rounded,
                          ),
                        ])
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: ChoiceChip(
                              showCheckmark: false,
                              visualDensity: VisualDensity.compact,
                              labelPadding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              avatar: Icon(
                                m.$3,
                                size: 15,
                                color:
                                    (m.$1 == 'split'
                                        ? _paymentMode.startsWith('split:')
                                        : _paymentMode == m.$1)
                                    ? Colors.white
                                    : KhataColors.brandIndigo,
                              ),
                              label: Text(
                                m.$2,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      (m.$1 == 'split'
                                          ? _paymentMode.startsWith('split:')
                                          : _paymentMode == m.$1)
                                      ? Colors.white
                                      : null,
                                ),
                              ),
                              selected: m.$1 == 'split'
                                  ? _paymentMode.startsWith('split:')
                                  : _paymentMode == m.$1,
                              selectedColor: KhataColors.brandIndigo,
                              backgroundColor: isDark
                                  ? KhataColors.darkCard
                                  : KhataColors.lightBg,
                              shape: const StadiumBorder(),
                              onSelected: (_) async {
                                if (m.$1 == 'split') {
                                  await _showSplitPaymentSheet(
                                    totals.grandTotal,
                                    symbol,
                                    customers,
                                    s.isHi,
                                  );
                                  return;
                                }
                                if (m.$1 == 'due' &&
                                    cart.selectedCustomer == null) {
                                  final ok = await _promptPayLaterCustomer(
                                    customers,
                                    s.isHi,
                                  );
                                  if (!ok) return;
                                }
                                setState(() {
                                  _paymentMode = m.$1;
                                  _splitDueAmount = 0.0;
                                });
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      SizedBox(
                        height: 48,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: isDark
                                  ? KhataColors.darkBorder
                                  : KhataColors.lightBorder,
                            ),
                          ),
                          onPressed: _saving
                              ? null
                              : () {
                                  ref
                                      .read(heldCartsProvider.notifier)
                                      .parkCart(cart, totals.grandTotal);
                                  ref.read(cartProvider.notifier).clear();
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        s.isHi
                                            ? 'बिल होल्ड पर सेव हो गया!'
                                            : 'Bill put on Hold!',
                                      ),
                                    ),
                                  );
                                },
                          icon: const Icon(
                            Icons.pause_circle_outline,
                            size: 18,
                          ),
                          label: Text(s.isHi ? 'होल्ड' : 'Hold'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: KhataColors.brandIndigo,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: _saving
                                ? null
                                : () => _completeCheckout(printReceipt: false),
                            child: _saving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    cart.docType == 'invoice'
                                        ? '${s.isHi ? 'बिल बनाएँ' : 'Collect'} $symbol${totals.grandTotal.toStringAsFixed(2)}'
                                        : '${s.saveBill} ($symbol${totals.grandTotal.toStringAsFixed(2)})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }

  Future<void> _showLineDiscountDialog(
    BuildContext context,
    CartLine line,
    String symbol,
  ) async {
    final ctrl = TextEditingController(
      text: line.discountAmount.toStringAsFixed(0),
    );
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Line Discount (${line.product.name})'),
        content: TextField(
          controller: ctrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(labelText: 'Discount Amount ($symbol)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              ref
                  .read(cartProvider.notifier)
                  .updateLineDiscount(
                    line.product.id,
                    double.tryParse(ctrl.text) ?? 0,
                  );
              Navigator.pop(ctx);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Future<void> _completeCheckout({required bool printReceipt}) async {
    final s = ref.read(stringsProvider);
    final biz = ref.read(businessProvider).valueOrNull;
    if (biz == null) return;
    final cart = ref.read(cartProvider);
    final totals = ref.read(cartTotalsProvider);
    if (cart.lines.isEmpty) return;

    if (_paymentMode == 'due' && cart.selectedCustomer == null) {
      final customers = (ref.read(partiesProvider).valueOrNull ?? [])
          .where((p) => p.kind == 'customer')
          .toList();
      final ok = await _promptPayLaterCustomer(customers, s.isHi);
      if (!ok) return;
    }

    final latestCart = ref.read(cartProvider);
    setState(() => _saving = true);
    try {
      final paid = latestCart.docType != 'invoice'
          ? 0.0
          : (_paymentMode == 'due'
                ? 0.0
                : (_paymentMode.startsWith('split:')
                      ? (totals.grandTotal - _splitDueAmount).clamp(
                          0.0,
                          totals.grandTotal,
                        )
                      : totals.grandTotal));
      final db = ref.read(khataDbProvider);
      final inv = await db.saveInvoice(
        biz: biz,
        docType: latestCart.docType,
        lines: latestCart.lines,
        extraCharges: latestCart.extraCharges,
        totals: totals,
        partyId: latestCart.selectedCustomer?.id,
        partyName: latestCart.selectedCustomer?.name ?? 'Walk-in Customer',
        paidAmount: paid,
        paymentModes: _paymentMode,
        extraMeta: latestCart.invoiceMeta,
      );
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(productsProvider);
      ref.invalidate(invoicesProvider);
      ref.invalidate(partiesProvider);

      if (!mounted) return;
      if (printReceipt) {
        final cfg = await db.getPrinterConfig();
        if (cfg.ip.isNotEmpty) {
          final sent = await _tryThermalLanPrint(db, biz, inv, cfg);
          if (sent && mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  'Bill ${inv.billNo} printed on thermal printer (${cfg.ip})',
                ),
              ),
            );
          } else {
            await _printPdfReceipt(biz, inv);
          }
        } else {
          await _printPdfReceipt(biz, inv);
        }
      }
      if (!mounted) return;
      if (widget.isEmbedded) {
        await context.push('/invoice-detail', extra: inv);
      } else {
        context.pushReplacement('/invoice-detail', extra: inv);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _tryThermalLanPrint(
    KhataOfflineDb db,
    BusinessProfile biz,
    InvoiceRecord inv,
    ({String ip, int port, int cols, bool kickDrawer}) cfg,
  ) async {
    try {
      final bytes = db.buildEscposReceiptBytes(
        biz: biz,
        inv: inv,
        cols: cfg.cols,
        kickDrawer: cfg.kickDrawer,
      );
      final socket = await Socket.connect(
        cfg.ip,
        cfg.port,
        timeout: const Duration(seconds: 2),
      );
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> _printPdfReceipt(BusinessProfile biz, InvoiceRecord inv) async {
    final cfg = await ref.read(invoiceTemplateProvider.future);
    await InvoicePdfBuilder.printOrSave(biz: biz, inv: inv, cfg: cfg);
  }
}

class _CartSegPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _CartSegPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? KhataColors.brandIndigo : Colors.transparent,
          borderRadius: BorderRadius.circular(22),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active
                ? Colors.white
                : (isDark ? KhataColors.navInactive : KhataColors.mutedSlate),
          ),
        ),
      ),
    );
  }
}

class _CartLineCard extends StatelessWidget {
  final CartLine line;
  final double lineTotal;
  final String symbol;
  final bool isDark;
  final VoidCallback onTapDiscount;
  final VoidCallback onDec;
  final VoidCallback onInc;
  final VoidCallback onRemove;
  final VoidCallback onTogglePack;

  const _CartLineCard({
    required this.line,
    required this.lineTotal,
    required this.symbol,
    required this.isDark,
    required this.onTapDiscount,
    required this.onDec,
    required this.onInc,
    required this.onRemove,
    required this.onTogglePack,
  });

  @override
  Widget build(BuildContext context) {
    final hasTierApplied = line.unitPrice < line.product.sellPrice;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CategoryIconBadge(
                  category: line.product.category,
                  size: 42,
                  iconSize: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: onTapDiscount,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                line.product.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            if (hasTierApplied) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: KhataColors.softEmerald(isDark),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'TIER',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: KhataColors.emerald,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          '$symbol${lineTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '$symbol${line.unitPrice.toStringAsFixed(2)} / ${line.product.unit}'
                          '${line.discountAmount > 0 ? ' • -$symbol${line.discountAmount.toStringAsFixed(0)} disc' : ''}',
                          style: const TextStyle(
                            fontSize: 11,
                            color: KhataColors.mutedSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                InkWell(
                  onTap: onDec,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isDark
                            ? KhataColors.darkBorder
                            : KhataColors.lightBorder,
                      ),
                    ),
                    child: const Icon(Icons.remove, size: 16),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    line.qty.toStringAsFixed(line.qty % 1 == 0 ? 0 : 1),
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 15,
                    ),
                  ),
                ),
                InkWell(
                  onTap: onInc,
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: const BoxDecoration(
                      color: KhataColors.brandIndigo,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add, size: 16, color: Colors.white),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: onRemove,
                  icon: const Icon(
                    Icons.delete_outline,
                    size: 19,
                    color: KhataColors.mutedSlate,
                  ),
                ),
              ],
            ),
            if (line.product.packUnit.isNotEmpty && line.product.packSize > 1)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    line.sellByPack
                        ? 'Pack (${line.product.packUnit} = ${line.product.packSize.toStringAsFixed(0)} ${line.product.unit})'
                        : 'Switch to ${line.product.packUnit}',
                    style: const TextStyle(fontSize: 11),
                  ),
                  onPressed: onTogglePack,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  const _SummaryRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 14, color: KhataColors.mutedSlate),
          ),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
