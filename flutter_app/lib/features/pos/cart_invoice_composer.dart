import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:share_plus/share_plus.dart';

import '../../core/catalog/invoice_templates.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import '../printkit/khazana_invoice_paper.dart';
import '../products/product_icons.dart';

/// Opens the Khazana-style `Save as estimate` bottom sheet (Screenshot 6):
/// Estimate | Proforma | Sale order | Challan, Add customer, Validity chips,
/// Note for customer, and unlimited 100% Free saving.
Future<void> showSaveAsEstimateSheet({
  required BuildContext context,
  required WidgetRef ref,
  required List<PartyAccount> customers,
  required VoidCallback onPickCustomer,
}) async {
  final cart = ref.read(cartProvider);
  final totals = ref.read(cartTotalsProvider);
  final biz =
      ref.read(businessProvider).valueOrNull ??
      const BusinessProfile(id: 'local', name: 'My Shop');
  final s = ref.read(stringsProvider);
  final symbol = biz.currencySymbol;

  String docType =
      const {
        'estimate',
        'proforma',
        'sale_order',
        'challan',
      }.contains(cart.docType)
      ? cart.docType
      : 'estimate';
  int validDays = cart.invoiceMeta.validDays;
  final noteCtrl = TextEditingController(text: cart.invoiceMeta.notes);
  bool saving = false;

  String labelForType(String t) => switch (t) {
    'proforma' => s.isHi ? 'प्रोफॉर्मा' : 'Proforma',
    'sale_order' => s.isHi ? 'सेल ऑर्डर' : 'Sale order',
    'challan' => s.isHi ? 'चालान' : 'Challan',
    _ => s.isHi ? 'अनुमान' : 'Estimate',
  };

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      final isDark = Theme.of(ctx).brightness == Brightness.dark;
      final sheetBg = isDark ? KhataColors.darkSurface : Colors.white;
      return StatefulBuilder(
        builder: (ctx, setSheet) => Consumer(
          builder: (ctx, sheetRef, _) {
            final liveCart = sheetRef.watch(cartProvider);
            final liveTotals = sheetRef.watch(cartTotalsProvider);
            final cust = liveCart.selectedCustomer;

            return Container(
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
                14 +
                    MediaQuery.of(ctx).viewInsets.bottom +
                    MediaQuery.of(ctx).padding.bottom,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white24
                              : const Color(0xFFD5D9E4),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            s.isHi
                                ? 'अनुमान के रूप में सेव करें'
                                : 'Save as estimate',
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

                    // 2x2 Document Type Selector Grid
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 3.1,
                      children: [
                        for (final opt in [
                          (
                            id: 'estimate',
                            label: s.isHi ? 'अनुमान' : 'Estimate',
                            icon: Icons.description_outlined,
                          ),
                          (
                            id: 'proforma',
                            label: s.isHi ? 'प्रोफॉर्मा' : 'Proforma',
                            icon: Icons.receipt_long_outlined,
                          ),
                          (
                            id: 'sale_order',
                            label: s.isHi ? 'सेल ऑर्डर' : 'Sale order',
                            icon: Icons.assignment_outlined,
                          ),
                          (
                            id: 'challan',
                            label: s.isHi ? 'चालान' : 'Challan',
                            icon: Icons.local_shipping_outlined,
                          ),
                        ])
                          InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => setSheet(() => docType = opt.id),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                              ),
                              decoration: BoxDecoration(
                                color: docType == opt.id
                                    ? KhataColors.softIndigo(isDark)
                                    : (isDark
                                          ? KhataColors.darkCard
                                          : const Color(0xFFF6F7FB)),
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: docType == opt.id
                                      ? KhataColors.brandIndigo
                                      : Colors.transparent,
                                  width: 1.5,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 28,
                                    height: 28,
                                    decoration: BoxDecoration(
                                      color: docType == opt.id
                                          ? KhataColors.brandIndigo
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Icon(
                                      opt.icon,
                                      size: 16,
                                      color: docType == opt.id
                                          ? Colors.white
                                          : KhataColors.mutedSlate,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      opt.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: docType == opt.id
                                            ? KhataColors.brandIndigo
                                            : null,
                                      ),
                                    ),
                                  ),
                                  if (docType == opt.id)
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: KhataColors.brandIndigo,
                                    ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Amount + Customer Card
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? KhataColors.darkCard
                            : const Color(0xFFF6F7FB),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$symbol${liveTotals.grandTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                Text(
                                  '${liveCart.lines.length} ${liveCart.lines.length == 1 ? 'line' : 'lines'}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: KhataColors.mutedSlate,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton.tonalIcon(
                            style: FilledButton.styleFrom(
                              backgroundColor: KhataColors.softIndigo(isDark),
                              foregroundColor: KhataColors.brandIndigo,
                              shape: const StadiumBorder(),
                            ),
                            onPressed: onPickCustomer,
                            icon: const Icon(
                              Icons.person_add_alt_1_outlined,
                              size: 17,
                            ),
                            label: Text(
                              cust?.name ??
                                  (s.isHi ? 'ग्राहक जोड़ें' : 'Add customer'),
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),

                    // WhatsApp Prompt Strip
                    InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        if (cust == null) {
                          onPickCustomer();
                        } else {
                          Share.share(
                            '${labelForType(docType)} from ${biz.name} for ${cust.name}: '
                            '$symbol${liveTotals.grandTotal.toStringAsFixed(2)} (${liveCart.lines.length} items)',
                          );
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: KhataColors.softIndigo(isDark),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 18,
                              color: KhataColors.mutedSlate,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                cust == null
                                    ? (s.isHi
                                          ? 'WhatsApp पर भेजने के लिए ग्राहक जोड़ें'
                                          : 'Add a customer to send it on WhatsApp')
                                    : (s.isHi
                                          ? '${cust.name} को WhatsApp पर भेजें'
                                          : 'Send to ${cust.name} on WhatsApp'),
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: KhataColors.mutedSlate,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Prices Valid For
                    Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 15,
                          color: KhataColors.mutedSlate,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          s.isHi ? 'कीमत मान्य अवधि' : 'Prices valid for',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: KhataColors.mutedSlate,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final d in const [7, 15, 30, 0]) ...[
                          Expanded(
                            child: InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setSheet(() => validDays = d),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: validDays == d
                                      ? KhataColors.brandIndigo
                                      : (isDark
                                            ? KhataColors.darkCard
                                            : const Color(0xFFF6F7FB)),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  d == 0
                                      ? (s.isHi ? 'असीमित' : 'No limit')
                                      : (s.isHi ? '$d दिन' : '$d days'),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: validDays == d ? Colors.white : null,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          if (d != 0) const SizedBox(width: 8),
                        ],
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Note for Customer
                    TextField(
                      controller: noteCtrl,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(
                          Icons.sticky_note_2_outlined,
                          size: 19,
                        ),
                        hintText: s.isHi
                            ? 'ग्राहक के लिए नोट'
                            : 'Note for the customer',
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Save Estimate Button (100% Free & Unlimited)
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.brandIndigo,
                          shape: const StadiumBorder(),
                        ),
                        onPressed: saving || liveCart.lines.isEmpty
                            ? null
                            : () async {
                                setSheet(() => saving = true);
                                try {
                                  final db = sheetRef.read(khataDbProvider);
                                  final nowMs =
                                      DateTime.now().millisecondsSinceEpoch;
                                  final dueMs = validDays > 0
                                      ? nowMs +
                                            validDays *
                                                const Duration(days: 1)
                                                    .inMilliseconds
                                      : null;
                                  final meta = liveCart.invoiceMeta.copyWith(
                                    validDays: validDays,
                                    dueDateMs: dueMs,
                                    clearDueDate: validDays == 0,
                                    notes: noteCtrl.text.trim(),
                                  );
                                  final inv = await db.saveInvoice(
                                    biz: biz,
                                    docType: docType,
                                    lines: liveCart.lines,
                                    extraCharges: liveCart.extraCharges,
                                    totals: liveTotals,
                                    partyId: cust?.id,
                                    partyName: cust?.name ?? 'Walk-in Customer',
                                    paidAmount: 0,
                                    paymentModes: 'estimate',
                                    extraMeta: meta,
                                  );
                                  sheetRef.read(cartProvider.notifier).clear();
                                  sheetRef.invalidate(invoicesProvider);
                                  if (ctx.mounted) {
                                    Navigator.pop(ctx);
                                    context.pushReplacement(
                                      '/invoice-detail',
                                      extra: inv,
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setSheet(() => saving = false);
                                  }
                                }
                              },
                        icon: const Icon(Icons.description_outlined, size: 19),
                        label: Text(
                          saving
                              ? '...'
                              : (s.isHi
                                    ? '${labelForType(docType)} सेव करें'
                                    : 'Save ${labelForType(docType).toLowerCase()}'),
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
        ),
      );
    },
  );
  noteCtrl.dispose();
}

/// Khazana-style B2B Tax Invoice Composer view rendered when `< Cart` is switched
/// to **`Invoice`** mode (Screenshot 7).
class CartInvoiceComposer extends ConsumerStatefulWidget {
  final String paymentMode;
  final ValueChanged<String> onPaymentModeChanged;
  final VoidCallback onPickCustomer;
  final VoidCallback onAddCharge;
  final VoidCallback onAddDiscount;
  final VoidCallback onSaveInvoice;
  final bool saving;
  final ValueChanged<CartLine> onTapLineDiscount;

  const CartInvoiceComposer({
    super.key,
    required this.paymentMode,
    required this.onPaymentModeChanged,
    required this.onPickCustomer,
    required this.onAddCharge,
    required this.onAddDiscount,
    required this.onSaveInvoice,
    required this.saving,
    required this.onTapLineDiscount,
  });

  @override
  ConsumerState<CartInvoiceComposer> createState() =>
      _CartInvoiceComposerState();
}

class _CartInvoiceComposerState extends ConsumerState<CartInvoiceComposer> {
  final _itemSearchCtrl = TextEditingController();
  bool _showAdjustment = false;
  late Future<String> _nextBillNoFuture;
  String? _loadedBizId;

  @override
  void dispose() {
    _itemSearchCtrl.dispose();
    super.dispose();
  }

  void _ensureBillNoFuture(String bizId, String docType) {
    final key = '$bizId:$docType';
    if (_loadedBizId != key) {
      _loadedBizId = key;
      _nextBillNoFuture = ref
          .read(khataDbProvider)
          .peekNextBillNo(bizId, docType);
    }
  }

  String _fmtDate(int ms) =>
      DateFormat('MMM d, yyyy').format(DateTime.fromMillisecondsSinceEpoch(ms));

  InvoiceRecord _buildPreviewRecord(
    BusinessProfile biz,
    CartState cart,
    CartTotals totals,
    String billNo,
  ) {
    final nowMs =
        cart.invoiceMeta.invoiceDateMs ?? DateTime.now().millisecondsSinceEpoch;
    final paid = widget.paymentMode == 'due' ? 0.0 : totals.grandTotal;
    return InvoiceRecord(
      id: 'draft-preview',
      businessId: biz.id,
      docType: cart.docType,
      billNo: billNo,
      partyId: cart.selectedCustomer?.id,
      partyName: cart.selectedCustomer?.name ?? 'Customer',
      subtotal: totals.subtotal,
      discountTotal: totals.discountTotal,
      taxTotal: totals.taxTotal,
      roundOff: totals.roundOff,
      grandTotal: totals.grandTotal,
      paidAmount: paid,
      dueAmount: widget.paymentMode == 'due' ? totals.grandTotal : 0,
      status: widget.paymentMode == 'due' ? 'unpaid' : 'paid',
      paymentModes: widget.paymentMode,
      createdAt: nowMs,
      items: [
        for (int i = 0; i < cart.lines.length; i++)
          InvoiceLineRecord(
            productId: cart.lines[i].product.id,
            name: cart.lines[i].product.name,
            hsnCode: cart.lines[i].product.hsnCode,
            unit: cart.lines[i].product.unit,
            qty: cart.lines[i].qty,
            unitPrice: cart.lines[i].unitPrice,
            discountAmount: cart.lines[i].discountAmount,
            taxRate: cart.lines[i].product.taxRate,
            cgst: totals.lineTaxes[i].cgst,
            sgst: totals.lineTaxes[i].sgst,
            igst: totals.lineTaxes[i].igst,
            lineTotal: totals.lineTaxes[i].lineTotal,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz =
        ref.watch(businessProvider).valueOrNull ??
        const BusinessProfile(id: 'local', name: 'My Shop');
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final cfg =
        ref.watch(invoiceTemplateProvider).valueOrNull ??
        const InvoiceTemplateConfig();
    final allProducts = ref.watch(productsProvider).valueOrNull ?? [];
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sym = biz.currencySymbol;
    _ensureBillNoFuture(biz.id, cart.docType);

    final invDateMs =
        cart.invoiceMeta.invoiceDateMs ?? DateTime.now().millisecondsSinceEpoch;
    final dueDateMs =
        cart.invoiceMeta.dueDateMs ??
        (invDateMs + const Duration(days: 15).inMilliseconds);

    final searchQ = _itemSearchCtrl.text.trim().toLowerCase();
    final matches = searchQ.isEmpty
        ? const <ProductItem>[]
        : allProducts
              .where(
                (p) =>
                    p.sellPrice > 0 &&
                    (p.name.toLowerCase().contains(searchQ) ||
                        p.sku.toLowerCase().contains(searchQ) ||
                        p.barcode.toLowerCase().contains(searchQ)),
              )
              .take(4)
              .toList();

    return Column(
      children: [
        Expanded(
          child: FutureBuilder<String>(
            future: _nextBillNoFuture,
            builder: (context, snap) {
              final nextBillNo = snap.data ?? 'INV-0001';
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  // 1. Invoice No. + Dates / PO / Transport Card
                  _ComposerCard(
                    isDark: isDark,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () =>
                          _editInvoiceMetaSheet(invDateMs, dueDateMs, s.isHi),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    nextBillNo,
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${_fmtDate(invDateMs)} · Due by ${_fmtDate(dueDateMs)}'
                                    '${cart.invoiceMeta.poNumber.isNotEmpty ? ' · PO ${cart.invoiceMeta.poNumber}' : ''}',
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: KhataColors.mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: KhataColors.mutedSlate,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 2. Templates Selector Card with Live Miniature Thumbnail
                  _ComposerCard(
                    isDark: isDark,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => showTemplatesModalSheet(
                        context: context,
                        ref: ref,
                        previewInvoice: cart.lines.isNotEmpty
                            ? _buildPreviewRecord(biz, cart, totals, nextBillNo)
                            : null,
                        extraMeta: cart.invoiceMeta,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: KhataColors.softIndigo(isDark),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.grid_view_outlined,
                                size: 19,
                                color: KhataColors.brandIndigo,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.isHi ? 'टेम्पलेट्स' : 'Templates',
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    cfg.look.name,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: KhataColors.mutedSlate,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            MiniTemplateThumbnail(
                              look: cfg.look,
                              selected: false,
                              overrideColor: cfg.look.isMonochrome
                                  ? null
                                  : cfg.effectivePrimary,
                              width: 34,
                              height: 44,
                            ),
                            const SizedBox(width: 6),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: KhataColors.mutedSlate,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 3. Bill From / Bill To / Ship To Card
                  _ComposerCard(
                    isDark: isDark,
                    child: Column(
                      children: [
                        ListTile(
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundColor: KhataColors.softIndigo(isDark),
                            child: const Icon(
                              Icons.storefront_outlined,
                              size: 18,
                              color: KhataColors.brandIndigo,
                            ),
                          ),
                          title: Text(
                            s.isHi ? 'बिल भेजने वाला' : 'Bill from',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            biz.name,
                            style: const TextStyle(fontSize: 12.5),
                          ),
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: KhataColors.mutedSlate,
                          ),
                          onTap: () => context.push('/profile'),
                        ),
                        const Divider(height: 1, indent: 64),
                        ListTile(
                          leading: CircleAvatar(
                            radius: 17,
                            backgroundColor: const Color(0xFFFEF3C7),
                            child: const Icon(
                              Icons.people_outline_rounded,
                              size: 18,
                              color: Color(0xFFD97706),
                            ),
                          ),
                          title: Text(
                            cart.selectedCustomer?.name ??
                                (s.isHi ? 'बिल प्राप्तकर्ता' : 'Bill to'),
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: cart.selectedCustomer == null
                              ? null
                              : Text(
                                  cart.selectedCustomer!.phone.isNotEmpty
                                      ? cart.selectedCustomer!.phone
                                      : 'Selected customer',
                                  style: const TextStyle(fontSize: 12),
                                ),
                          trailing: CircleAvatar(
                            radius: 15,
                            backgroundColor: KhataColors.softIndigo(isDark),
                            child: const Icon(
                              Icons.add,
                              size: 17,
                              color: KhataColors.brandIndigo,
                            ),
                          ),
                          onTap: widget.onPickCustomer,
                        ),
                        const Divider(height: 1, indent: 64),
                        ListTile(
                          dense: true,
                          leading: const SizedBox(width: 34),
                          title: Text(
                            cart.invoiceMeta.shipToName.isEmpty
                                ? (s.isHi
                                      ? '+ शिपिंग पता जोड़ें'
                                      : '+ Ship to address')
                                : 'Ship to: ${cart.invoiceMeta.shipToName}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: KhataColors.brandIndigo,
                            ),
                          ),
                          onTap: () => _editShipToSheet(s.isHi),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 4. Items Card + Quick Item Adder + Subtotal
                  _ComposerCard(
                    isDark: isDark,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 17,
                                backgroundColor: KhataColors.softEmerald(
                                  isDark,
                                ),
                                child: const Icon(
                                  Icons.receipt_long_outlined,
                                  size: 18,
                                  color: KhataColors.emerald,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.isHi ? 'आइटम्स' : 'Items',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    Text(
                                      '${cart.lines.length} items',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: KhataColors.mutedSlate,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.qr_code_scanner_rounded,
                                  size: 20,
                                ),
                                onPressed: () => context.push('/pos'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _itemSearchCtrl,
                            onChanged: (_) => setState(() {}),
                            decoration: InputDecoration(
                              hintText: s.isHi
                                  ? 'आइटम खोजें या जोड़ें...'
                                  : 'Search item to add...',
                              prefixIcon: const Icon(Icons.search, size: 19),
                              isDense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 9,
                              ),
                            ),
                          ),
                          if (matches.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            for (final p in matches)
                              ListTile(
                                dense: true,
                                contentPadding: EdgeInsets.zero,
                                title: Text(p.name),
                                trailing: Text(
                                  '$sym${p.sellPrice.toStringAsFixed(0)} +',
                                  style: const TextStyle(
                                    color: KhataColors.brandIndigo,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onTap: () {
                                  ref.read(cartProvider.notifier).addProduct(p);
                                  _itemSearchCtrl.clear();
                                  setState(() {});
                                },
                              ),
                          ],
                          const SizedBox(height: 8),
                          for (int i = 0; i < cart.lines.length; i++) ...[
                            if (i > 0) const Divider(height: 14),
                            _buildComposerLineItem(
                              cart.lines[i],
                              totals.lineTaxes[i].lineTotal,
                              sym,
                              isDark,
                            ),
                          ],
                          const Divider(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                s.subtotal,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '$sym${totals.subtotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 5. Adjustment + Total Card
                  _ComposerCard(
                    isDark: isDark,
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        children: [
                          InkWell(
                            onTap: () => setState(
                              () => _showAdjustment = !_showAdjustment,
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.tune_rounded,
                                  size: 20,
                                  color: KhataColors.mutedSlate,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.isHi ? 'समायोजन' : 'Adjustment',
                                        style: const TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        s.isHi
                                            ? 'छूट, टैक्स और शिपिंग जोड़ें'
                                            : 'Add discount, tax & shipping',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: KhataColors.mutedSlate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(
                                  Icons.unfold_more_rounded,
                                  color: KhataColors.mutedSlate,
                                ),
                              ],
                            ),
                          ),
                          if (_showAdjustment) ...[
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: widget.onAddCharge,
                                    icon: const Icon(Icons.add, size: 16),
                                    label: Text(
                                      s.isHi ? 'शिपिंग/चार्ज' : 'Add charge',
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: FilledButton.tonalIcon(
                                    onPressed: widget.onAddDiscount,
                                    icon: const Icon(Icons.percent, size: 16),
                                    label: Text(
                                      s.isHi ? 'छूट' : 'Add discount',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (biz.taxMode == TaxMode.indiaGst)
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: const Text(
                                  'Interstate Supply (IGST)',
                                  style: TextStyle(fontSize: 13.5),
                                ),
                                value: cart.isInterstate,
                                onChanged: (v) => ref
                                    .read(cartProvider.notifier)
                                    .setInterstate(v),
                              ),
                          ],
                          const Divider(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                s.isHi ? 'कुल राशि' : 'Total',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                '$sym${totals.grandTotal.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 6. Payment Method & Terms Card
                  _ComposerCard(
                    isDark: isDark,
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.payments_outlined,
                            size: 20,
                          ),
                          title: Text(
                            s.isHi ? 'पेमेंट तरीका' : 'Payment method',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatPaymentLabel(widget.paymentMode),
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: KhataColors.mutedSlate,
                                ),
                              ),
                              const Icon(
                                Icons.chevron_right_rounded,
                                color: KhataColors.mutedSlate,
                              ),
                            ],
                          ),
                          onTap: () => _pickPaymentMethodSheet(s.isHi),
                        ),
                        const Divider(height: 1, indent: 54),
                        ListTile(
                          leading: const Icon(
                            Icons.description_outlined,
                            size: 20,
                          ),
                          title: Text(
                            s.isHi ? 'नियम व नोट्स' : 'Terms or notes',
                            style: const TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: cart.invoiceMeta.terms.isNotEmpty
                              ? Text(
                                  cart.invoiceMeta.terms,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                )
                              : null,
                          trailing: const Icon(
                            Icons.chevron_right_rounded,
                            color: KhataColors.mutedSlate,
                          ),
                          onTap: () => _editTermsSheet(s.isHi),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),

                  // 7. Signature & Attachments Card (Free Offline!)
                  _ComposerCard(
                    isDark: isDark,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ListTile(
                            leading: const Icon(Icons.draw_outlined, size: 20),
                            title: Text(
                              s.isHi ? 'हस्ताक्षर' : 'Signature',
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            subtitle: cart.invoiceMeta.signatureText.isNotEmpty
                                ? Text(cart.invoiceMeta.signatureText)
                                : null,
                            trailing: const Icon(
                              Icons.chevron_right_rounded,
                              color: KhataColors.mutedSlate,
                            ),
                            onTap: () => _editSignatureSheet(biz, s.isHi),
                          ),
                          const Divider(height: 1, indent: 54),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.attach_file_rounded,
                                      size: 20,
                                      color: KhataColors.mutedSlate,
                                    ),
                                    const SizedBox(width: 14),
                                    Text(
                                      s.isHi ? 'अटैचमेंट्स' : 'Attachments',
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    for (final path
                                        in cart.invoiceMeta.attachments)
                                      InputChip(
                                        label: Text(
                                          p.basename(path),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        onDeleted: () {
                                          final next = [
                                            ...cart.invoiceMeta.attachments,
                                          ]..remove(path);
                                          ref
                                              .read(cartProvider.notifier)
                                              .updateMeta(
                                                cart.invoiceMeta.copyWith(
                                                  attachments: next,
                                                ),
                                              );
                                        },
                                      ),
                                    InkWell(
                                      onTap: _pickAttachment,
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: KhataColors.softIndigo(isDark),
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.add,
                                          color: KhataColors.brandIndigo,
                                        ),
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
                  const SizedBox(height: 10),

                  // 8. Mark as Paid / Unpaid Card
                  _ComposerCard(
                    isDark: isDark,
                    child: ListTile(
                      leading: const Icon(
                        Icons.bookmark_border_rounded,
                        size: 20,
                      ),
                      title: Text(
                        s.isHi ? 'स्थिति (Mark as)' : 'Mark as',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: widget.paymentMode == 'due'
                              ? KhataColors.softIndigo(isDark)
                              : KhataColors.softEmerald(isDark),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.paymentMode == 'due'
                                  ? '• Unpaid'
                                  : '• Paid',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: widget.paymentMode == 'due'
                                    ? KhataColors.brandIndigo
                                    : KhataColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.chevron_right_rounded, size: 16),
                          ],
                        ),
                      ),
                      onTap: () => widget.onPaymentModeChanged(
                        widget.paymentMode == 'due' ? 'cash' : 'due',
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),

        // Bottom Sticky Dock: Preview | Save (Screenshot 7)
        Container(
          padding: EdgeInsets.fromLTRB(
            16,
            10,
            16,
            12 + MediaQuery.of(context).padding.bottom,
          ),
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
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KhataColors.brandIndigo,
                      side: BorderSide(
                        color: isDark
                            ? KhataColors.darkBorder
                            : KhataColors.lightBorder,
                      ),
                      shape: const StadiumBorder(),
                    ),
                    onPressed: cart.lines.isEmpty
                        ? null
                        : () {
                            final draftInv = _buildPreviewRecord(
                              biz,
                              cart,
                              totals,
                              'INV-PREVIEW',
                            );
                            context.push('/invoice-templates', extra: draftInv);
                          },
                    child: Text(
                      s.isHi ? 'प्रीव्यू' : 'Preview',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: widget.saving || cart.lines.isEmpty
                        ? null
                        : widget.onSaveInvoice,
                    child: widget.saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            s.isHi ? 'सेव करें' : 'Save',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildComposerLineItem(
    CartLine line,
    double lineTotal,
    String sym,
    bool isDark,
  ) {
    return InkWell(
      onTap: () => widget.onTapLineDiscount(line),
      child: Row(
        children: [
          CategoryIconBadge(
            category: line.product.category,
            size: 38,
            iconSize: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  line.product.name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                Text(
                  '${line.qty.toStringAsFixed(line.qty % 1 == 0 ? 0 : 1)} × $sym${line.unitPrice.toStringAsFixed(2)}',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: KhataColors.mutedSlate,
                  ),
                ),
                if (line.product.taxRate > 0) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: KhataColors.softIndigo(isDark),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'GST ${line.product.taxRate.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          Text(
            '$sym${lineTotal.toStringAsFixed(2)}',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.chevron_right_rounded,
            size: 18,
            color: KhataColors.mutedSlate,
          ),
        ],
      ),
    );
  }

  Future<void> _pickAttachment() async {
    final res = await FilePicker.platform.pickFiles();
    final path = res?.files.single.path;
    if (path == null || path.isEmpty || !mounted) return;
    final cur = ref.read(cartProvider).invoiceMeta;
    ref
        .read(cartProvider.notifier)
        .updateMeta(cur.copyWith(attachments: [...cur.attachments, path]));
  }

  Future<void> _editInvoiceMetaSheet(
    int invDateMs,
    int dueDateMs,
    bool isHi,
  ) async {
    final cur = ref.read(cartProvider).invoiceMeta;
    var chosenInvMs = invDateMs;
    var chosenDueMs = dueDateMs;
    var reverseCharge = cur.reverseCharge;
    final poCtrl = TextEditingController(text: cur.poNumber);
    final vehCtrl = TextEditingController(text: cur.vehicleNo);
    final transCtrl = TextEditingController(text: cur.transporter);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              4,
              18,
              18 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    isHi ? 'इनवॉइस विवरण' : 'Invoice details',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.fromMillisecondsSinceEpoch(
                                chosenInvMs,
                              ),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setSheet(
                                () =>
                                    chosenInvMs = picked.millisecondsSinceEpoch,
                              );
                            }
                          },
                          icon: const Icon(Icons.calendar_today, size: 15),
                          label: Text(_fmtDate(chosenInvMs)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.fromMillisecondsSinceEpoch(
                                chosenDueMs,
                              ),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2035),
                            );
                            if (picked != null) {
                              setSheet(
                                () =>
                                    chosenDueMs = picked.millisecondsSinceEpoch,
                              );
                            }
                          },
                          icon: const Icon(Icons.event_available, size: 15),
                          label: Text('Due ${_fmtDate(chosenDueMs)}'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: poCtrl,
                    decoration: const InputDecoration(labelText: 'PO Number'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: vehCtrl,
                    decoration: const InputDecoration(labelText: 'Vehicle No.'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: transCtrl,
                    decoration: const InputDecoration(labelText: 'Transporter'),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Reverse Charge'),
                    value: reverseCharge,
                    onChanged: (v) => setSheet(() => reverseCharge = v),
                  ),
                  const SizedBox(height: 10),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: () {
                      ref
                          .read(cartProvider.notifier)
                          .updateMeta(
                            cur.copyWith(
                              invoiceDateMs: chosenInvMs,
                              dueDateMs: chosenDueMs,
                              poNumber: poCtrl.text.trim(),
                              vehicleNo: vehCtrl.text.trim(),
                              transporter: transCtrl.text.trim(),
                              reverseCharge: reverseCharge,
                            ),
                          );
                      Navigator.pop(ctx);
                    },
                    child: Text(isHi ? 'सेव करें' : 'Save details'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    poCtrl.dispose();
    vehCtrl.dispose();
    transCtrl.dispose();
  }

  Future<void> _editShipToSheet(bool isHi) async {
    final cur = ref.read(cartProvider).invoiceMeta;
    final nameCtrl = TextEditingController(text: cur.shipToName);
    final addrCtrl = TextEditingController(text: cur.shipToAddress);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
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
                isHi ? 'शिपिंग पता (Ship to)' : 'Ship to',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Receiver / Godown Name',
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: addrCtrl,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Shipping Address',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                ),
                onPressed: () {
                  ref
                      .read(cartProvider.notifier)
                      .updateMeta(
                        cur.copyWith(
                          shipToName: nameCtrl.text.trim(),
                          shipToAddress: addrCtrl.text.trim(),
                        ),
                      );
                  Navigator.pop(ctx);
                },
                child: Text(isHi ? 'सेव करें' : 'Save Ship to'),
              ),
            ],
          ),
        ),
      ),
    );
    nameCtrl.dispose();
    addrCtrl.dispose();
  }

  Future<void> _pickPaymentMethodSheet(bool isHi) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final m in const [
              ('cash', 'Cash', Icons.payments_outlined),
              ('upi', 'QR Pay / UPI', Icons.qr_code_2_rounded),
              ('card', 'Card', Icons.credit_card_outlined),
              ('transfer', 'Bank Transfer', Icons.account_balance_outlined),
              ('due', 'Pay Later (Credit)', Icons.schedule),
            ])
              ListTile(
                leading: Icon(m.$3, color: KhataColors.brandIndigo),
                title: Text(m.$2),
                trailing: widget.paymentMode == m.$1
                    ? const Icon(Icons.check, color: KhataColors.brandIndigo)
                    : null,
                onTap: () {
                  widget.onPaymentModeChanged(m.$1);
                  Navigator.pop(ctx);
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _editTermsSheet(bool isHi) async {
    final cur = ref.read(cartProvider).invoiceMeta;
    final ctrl = TextEditingController(text: cur.terms);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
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
                isHi ? 'नियम व शर्तें' : 'Terms & conditions',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'Goods once sold will not be taken back...',
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                ),
                onPressed: () {
                  ref
                      .read(cartProvider.notifier)
                      .updateMeta(cur.copyWith(terms: ctrl.text.trim()));
                  Navigator.pop(ctx);
                },
                child: Text(isHi ? 'सेव करें' : 'Save Terms'),
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }

  Future<void> _editSignatureSheet(BusinessProfile biz, bool isHi) async {
    final cur = ref.read(cartProvider).invoiceMeta;
    final ctrl = TextEditingController(
      text: cur.signatureText.isNotEmpty ? cur.signatureText : biz.ownerName,
    );
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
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
                isHi ? 'अधिकृत हस्ताक्षर' : 'Authorised signature name',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                decoration: InputDecoration(
                  hintText: biz.ownerName.isNotEmpty ? biz.ownerName : biz.name,
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                ),
                onPressed: () {
                  ref
                      .read(cartProvider.notifier)
                      .updateMeta(
                        cur.copyWith(signatureText: ctrl.text.trim()),
                      );
                  Navigator.pop(ctx);
                },
                child: Text(isHi ? 'सेव करें' : 'Save Signature'),
              ),
            ],
          ),
        ),
      ),
    );
    ctrl.dispose();
  }
}

class _ComposerCard extends StatelessWidget {
  final bool isDark;
  final Widget child;
  const _ComposerCard({required this.isDark, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? KhataColors.darkCard : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? KhataColors.darkBorder : KhataColors.lightBorder,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: child,
    );
  }
}
