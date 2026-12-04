import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../bridge/khataone_engine.dart';
import '../../core/models/models.dart';
import '../../core/printing/invoice_pdf_builder.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../products/product_icons.dart';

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
              initialChildSize: 0.65,
              maxChildSize: 0.9,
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
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            isHi ? 'ग्राहक चुनें' : 'Select customer',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () async {
                            final created = await ctx.push<PartyAccount?>(
                              '/party-form?kind=customer',
                            );
                            if (created != null && ctx.mounted) {
                              Navigator.pop(ctx, created);
                            }
                          },
                          icon: const Icon(Icons.person_add_alt_1, size: 17),
                          label: Text(
                            isHi ? 'नया ग्राहक' : 'New customer',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            ref
                                .read(cartProvider.notifier)
                                .selectCustomer(null);
                            Navigator.pop(ctx);
                          },
                          child: Text(isHi ? 'हटाएँ' : 'Walk-in'),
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
                            : 'Search customer name or phone',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        isDense: true,
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isHi
                                      ? 'कोई ग्राहक नहीं मिला'
                                      : 'No customers yet',
                                  style: const TextStyle(
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: KhataColors.brandIndigo,
                                    shape: const StadiumBorder(),
                                  ),
                                  onPressed: () async {
                                    final created = await ctx
                                        .push<PartyAccount?>(
                                          '/party-form?kind=customer',
                                        );
                                    if (created != null && ctx.mounted) {
                                      Navigator.pop(ctx, created);
                                    }
                                  },
                                  icon: const Icon(Icons.person_add_alt_1),
                                  label: Text(
                                    isHi ? 'नया ग्राहक जोड़ें' : 'Add customer',
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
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
                                  backgroundColor: KhataColors.softIndigo(
                                    isDark,
                                  ),
                                  child: Text(
                                    c.name.isNotEmpty
                                        ? c.name[0].toUpperCase()
                                        : 'C',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: KhataColors.brandIndigo,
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

  Future<void> _showBillDiscountDialog(
    CartTotals totals,
    String symbol,
    bool isHi,
  ) async {
    final ctrl = TextEditingController();
    final disc = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isHi ? 'बिल पर छूट' : 'Bill Discount'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: '${isHi ? 'छूट राशि' : 'Discount amount'} ($symbol)',
            hintText: '0',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isHi ? 'रद्द करें' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.pop(ctx, double.tryParse(ctrl.text.trim()) ?? 0.0),
            child: Text(isHi ? 'लागू करें' : 'Apply'),
          ),
        ],
      ),
    );
    if (disc != null && disc >= 0) {
      ref.read(cartProvider.notifier).setBillDiscount(disc);
    }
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
        // Header: < Cart [count] + Estimate pill + Red Trash button (Screenshot 9)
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
              const Spacer(),
              Material(
                color: cart.docType == 'estimate'
                    ? KhataColors.brandIndigo
                    : KhataColors.softIndigo(isDark),
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => ref
                      .read(cartProvider.notifier)
                      .setDocType(
                        cart.docType == 'estimate' ? 'invoice' : 'estimate',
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
                          color: cart.docType == 'estimate'
                              ? Colors.white
                              : (isDark
                                    ? KhataColors.navIndigoLight
                                    : KhataColors.brandIndigo),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          s.isHi ? 'अनुमान' : 'Estimate',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: cart.docType == 'estimate'
                                ? Colors.white
                                : (isDark
                                      ? KhataColors.navIndigoLight
                                      : KhataColors.brandIndigo),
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

        // Segmented Pill: Retail (Invoice) | Challan (plus IGST when applicable)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              Expanded(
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
                          label: s.isHi ? 'रिटेल बिल' : 'Retail',
                          active: cart.docType == 'invoice',
                          onTap: () => ref
                              .read(cartProvider.notifier)
                              .setDocType('invoice'),
                        ),
                      ),
                      Expanded(
                        child: _CartSegPill(
                          label: s.isHi ? 'चालान' : 'Challan',
                          active: cart.docType == 'challan',
                          onTap: () => ref
                              .read(cartProvider.notifier)
                              .setDocType('challan'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (biz?.taxMode == TaxMode.indiaGst) ...[
                const SizedBox(width: 8),
                FilterChip(
                  label: const Text('IGST', style: TextStyle(fontSize: 12)),
                  selected: cart.isInterstate,
                  onSelected: (v) =>
                      ref.read(cartProvider.notifier).setInterstate(v),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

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
                                      backgroundColor: KhataColors.softEmerald(
                                        isDark,
                                      ),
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
                                          visualDensity: VisualDensity.compact,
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
                                                preDisc * o.discountPct / 100.0;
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
                          'due',
                          s.isHi ? 'उधार (Pay Later)' : 'Pay Later',
                          Icons.schedule,
                        ),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            showCheckmark: false,
                            avatar: Icon(
                              m.$3,
                              size: 16,
                              color: _paymentMode == m.$1
                                  ? Colors.white
                                  : KhataColors.brandIndigo,
                            ),
                            label: Text(
                              m.$2,
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: _paymentMode == m.$1
                                    ? Colors.white
                                    : null,
                              ),
                            ),
                            selected: _paymentMode == m.$1,
                            selectedColor: KhataColors.brandIndigo,
                            backgroundColor: isDark
                                ? KhataColors.darkCard
                                : KhataColors.lightBg,
                            shape: const StadiumBorder(),
                            onSelected: (_) async {
                              if (m.$1 == 'due' &&
                                  cart.selectedCustomer == null) {
                                final ok = await _promptPayLaterCustomer(
                                  customers,
                                  s.isHi,
                                );
                                if (!ok) return;
                              }
                              setState(() => _paymentMode = m.$1);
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
                            : () => _completeCheckout(printReceipt: true),
                        icon: const Icon(Icons.print_outlined, size: 18),
                        label: Text(s.isHi ? 'प्रिंट' : 'Print'),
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
      final paid = (latestCart.docType != 'invoice' || _paymentMode == 'due')
          ? 0.0
          : totals.grandTotal;
      final db = ref.read(khataDbProvider);
      final inv = await db.saveInvoice(
        biz: biz,
        docType: latestCart.docType,
        lines: latestCart.lines,
        totals: totals,
        partyId: latestCart.selectedCustomer?.id,
        partyName: latestCart.selectedCustomer?.name ?? 'Walk-in Customer',
        paidAmount: paid,
        paymentModes: _paymentMode,
      );
      ref.read(cartProvider.notifier).clear();
      ref.invalidate(productsProvider);
      ref.invalidate(invoicesProvider);
      ref.invalidate(partiesProvider);

      if (!mounted) return;
      if (!widget.isEmbedded) Navigator.pop(context);

      if (printReceipt) {
        final cfg = await db.getPrinterConfig();
        if (cfg.ip.isNotEmpty) {
          final sent = await _tryThermalLanPrint(db, biz, inv, cfg);
          if (sent) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    'Bill ${inv.billNo} printed on thermal printer (${cfg.ip})',
                  ),
                ),
              );
            }
            return;
          }
        }
        await _printPdfReceipt(biz, inv);
      } else {
        await _showSuccessDialog(biz, inv);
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

  Future<void> _showSuccessDialog(
    BusinessProfile biz,
    InvoiceRecord inv,
  ) async {
    final db = ref.read(khataDbProvider);
    final upiUri = biz.upiId.isNotEmpty
        ? db.native.buildUpiQr(biz.upiId, biz.name, inv.grandTotal, inv.billNo)
        : '';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.check_circle, color: KhataColors.emerald),
            const SizedBox(width: 8),
            Text('Bill ${inv.billNo} Saved'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Total: ${biz.currencySymbol}${inv.grandTotal.toStringAsFixed(2)} (${inv.status.toUpperCase()})',
            ),
            if (upiUri.isNotEmpty && inv.dueAmount <= 0) ...[
              const SizedBox(height: 12),
              QrImageView(data: upiUri, size: 150),
              const Text('Scan UPI QR to Pay', style: TextStyle(fontSize: 12)),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Done'),
          ),
          FilledButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              _printPdfReceipt(biz, inv);
            },
            icon: const Icon(Icons.print),
            label: const Text('Print Receipt'),
          ),
        ],
      ),
    );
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
