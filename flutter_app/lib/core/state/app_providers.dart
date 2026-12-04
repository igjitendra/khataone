import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../bridge/khataone_engine.dart';
import '../catalog/invoice_templates.dart';
import '../i18n/app_strings.dart';
import '../models/models.dart';

double _round2(double v) => (v * 100.0).roundToDouble() / 100.0;

final khataDbProvider = Provider<KhataOfflineDb>(
  (ref) => KhataOfflineDb.instance,
);

final localeProvider = StateProvider<String>((ref) => 'en');
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.light);

Future<void> setAppLocale(WidgetRef ref, String code) async {
  ref.read(localeProvider.notifier).state = code;
  await ref.read(khataDbProvider).setKv('app_locale', code);
}

final localeBootProvider = FutureProvider<void>((ref) async {
  final saved = await ref.read(khataDbProvider).getKv('app_locale');
  if (saved != null && saved.isNotEmpty) {
    ref.read(localeProvider.notifier).state = saved;
  }
});

final stringsProvider = Provider<AppStrings>((ref) {
  final lang = ref.watch(localeProvider);
  return AppStrings(lang);
});

class BusinessNotifier extends AsyncNotifier<BusinessProfile> {
  @override
  Future<BusinessProfile> build() async {
    return ref.read(khataDbProvider).getActiveBusiness();
  }

  Future<void> updateProfile(BusinessProfile updated) async {
    await ref.read(khataDbProvider).updateBusiness(updated);
    state = AsyncData(updated);
    ref.invalidate(allBusinessesProvider);
  }

  Future<void> setNiche(String nicheId) async {
    final biz = await future;
    await ref.read(khataDbProvider).setKv('business_niche_${biz.id}', nicheId);
    ref.invalidate(businessNicheProvider);
  }

  Future<void> switchBusiness(String businessId) async {
    await ref.read(khataDbProvider).switchBusiness(businessId);
    ref.read(cartProvider.notifier).clear();
    ref.invalidateSelf();
    ref.invalidate(allBusinessesProvider);
    ref.invalidate(businessNicheProvider);
  }

  Future<void> createBusiness(
    String name,
    TaxMode taxMode, {
    String nicheId = 'grocery',
  }) async {
    final created = await ref
        .read(khataDbProvider)
        .createBusiness(name: name, taxMode: taxMode);
    await ref
        .read(khataDbProvider)
        .setKv('business_niche_${created.id}', nicheId);
    ref.read(cartProvider.notifier).clear();
    ref.invalidateSelf();
    ref.invalidate(allBusinessesProvider);
    ref.invalidate(businessNicheProvider);
  }
}

final businessProvider =
    AsyncNotifierProvider<BusinessNotifier, BusinessProfile>(
      BusinessNotifier.new,
    );

final businessNicheProvider = FutureProvider<String>((ref) async {
  final biz = await ref.watch(businessProvider.future);
  final saved = await ref
      .read(khataDbProvider)
      .getKv('business_niche_${biz.id}');
  return (saved == null || saved.isEmpty) ? 'grocery' : saved;
});

class InvoiceTemplateNotifier extends AsyncNotifier<InvoiceTemplateConfig> {
  @override
  Future<InvoiceTemplateConfig> build() async {
    final biz = await ref.watch(businessProvider.future);
    final raw = await ref.read(khataDbProvider).getKv('invoice_tpl_${biz.id}');
    return InvoiceTemplateConfig.fromJson(raw);
  }

  Future<void> saveConfig(InvoiceTemplateConfig cfg) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .setKv('invoice_tpl_${biz.id}', cfg.toJson());
    state = AsyncData(cfg);
  }
}

final invoiceTemplateProvider =
    AsyncNotifierProvider<InvoiceTemplateNotifier, InvoiceTemplateConfig>(
      InvoiceTemplateNotifier.new,
    );

final allBusinessesProvider = FutureProvider<List<BusinessProfile>>((ref) {
  ref.watch(businessProvider);
  return ref.read(khataDbProvider).listBusinesses();
});

class ProductsNotifier extends AsyncNotifier<List<ProductItem>> {
  @override
  Future<List<ProductItem>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadProducts(biz.id);
  }

  Future<void> saveProduct(ProductItem item) async {
    await ref.read(khataDbProvider).saveProduct(item);
    ref.invalidateSelf();
  }

  Future<void> saveProductsBatch(List<ProductItem> items) async {
    await ref.read(khataDbProvider).saveProductsBatch(items);
    ref.invalidateSelf();
  }

  Future<void> deleteProduct(String id) async {
    await ref.read(khataDbProvider).deleteProduct(id);
    ref.invalidateSelf();
  }
}

final productsProvider =
    AsyncNotifierProvider<ProductsNotifier, List<ProductItem>>(
      ProductsNotifier.new,
    );

class PartiesNotifier extends AsyncNotifier<List<PartyAccount>> {
  @override
  Future<List<PartyAccount>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadParties(biz.id);
  }

  Future<void> saveParty(PartyAccount party) async {
    await ref.read(khataDbProvider).saveParty(party);
    ref.invalidateSelf();
  }

  Future<void> settleBalance(String partyId, double amount) async {
    await ref.read(khataDbProvider).recordPartySettlement(partyId, amount);
    ref.invalidateSelf();
  }
}

final partiesProvider =
    AsyncNotifierProvider<PartiesNotifier, List<PartyAccount>>(
      PartiesNotifier.new,
    );

class InvoicesNotifier extends AsyncNotifier<List<InvoiceRecord>> {
  @override
  Future<List<InvoiceRecord>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadInvoices(biz.id);
  }
}

final invoicesProvider =
    AsyncNotifierProvider<InvoicesNotifier, List<InvoiceRecord>>(
      InvoicesNotifier.new,
    );

class ExpensesNotifier extends AsyncNotifier<List<ExpenseRecord>> {
  @override
  Future<List<ExpenseRecord>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadExpenses(biz.id);
  }

  Future<void> addExpense(
    String category,
    double amount,
    String mode,
    String note,
  ) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .addExpense(biz.id, category, amount, mode, note);
    ref.invalidateSelf();
  }
}

final expensesProvider =
    AsyncNotifierProvider<ExpensesNotifier, List<ExpenseRecord>>(
      ExpensesNotifier.new,
    );

class PurchaseOrdersNotifier extends AsyncNotifier<List<PurchaseOrderRecord>> {
  @override
  Future<List<PurchaseOrderRecord>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadPurchaseOrders(biz.id);
  }

  Future<void> createPo({
    String? supplierId,
    required String supplierName,
    required List<PurchaseOrderItem> items,
    bool receiveImmediately = false,
    double paidAmount = 0,
  }) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .createPurchaseOrder(
          businessId: biz.id,
          supplierId: supplierId,
          supplierName: supplierName,
          items: items,
          receiveImmediately: receiveImmediately,
          paidAmount: paidAmount,
        );
    ref.invalidateSelf();
    if (receiveImmediately) {
      ref.invalidate(productsProvider);
      ref.invalidate(partiesProvider);
    }
  }

  Future<void> receivePo(String poId, double paidAmount) async {
    await ref
        .read(khataDbProvider)
        .receivePurchaseOrder(poId, paidAmount: paidAmount);
    ref.invalidateSelf();
    ref.invalidate(productsProvider);
    ref.invalidate(partiesProvider);
  }
}

final purchaseOrdersProvider =
    AsyncNotifierProvider<PurchaseOrdersNotifier, List<PurchaseOrderRecord>>(
      PurchaseOrdersNotifier.new,
    );

class OffersNotifier extends AsyncNotifier<List<OfferRule>> {
  @override
  Future<List<OfferRule>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadOffers(biz.id);
  }

  Future<void> saveOffer(OfferRule offer) async {
    await ref.read(khataDbProvider).saveOffer(offer);
    ref.invalidateSelf();
  }

  Future<void> toggle(String id, bool active) async {
    await ref.read(khataDbProvider).toggleOffer(id, active);
    ref.invalidateSelf();
  }

  Future<void> remove(String id) async {
    await ref.read(khataDbProvider).deleteOffer(id);
    ref.invalidateSelf();
  }
}

final offersProvider = AsyncNotifierProvider<OffersNotifier, List<OfferRule>>(
  OffersNotifier.new,
);

class StaffPinsNotifier extends AsyncNotifier<List<StaffPinEntry>> {
  @override
  Future<List<StaffPinEntry>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadStaffPins(biz.id);
  }

  Future<void> addPin(String name, String role, String rawPin) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .addStaffPin(
          businessId: biz.id,
          name: name,
          role: role,
          rawPin: rawPin,
        );
    ref.invalidateSelf();
  }

  Future<void> deletePin(String id) async {
    await ref.read(khataDbProvider).deleteStaffPin(id);
    ref.invalidateSelf();
  }
}

final staffPinsProvider =
    AsyncNotifierProvider<StaffPinsNotifier, List<StaffPinEntry>>(
      StaffPinsNotifier.new,
    );

/// Optional local PIN lock state (never blocks launch unless owner explicitly sets a PIN and locks).
final appLockedProvider = StateProvider<bool>((ref) => false);

class CartState {
  final List<CartLine> lines;
  final double billDiscount;
  final bool isInterstate;
  final String docType; // 'invoice' | 'estimate' | 'challan'
  final PartyAccount? selectedCustomer;

  const CartState({
    this.lines = const [],
    this.billDiscount = 0,
    this.isInterstate = false,
    this.docType = 'invoice',
    this.selectedCustomer,
  });

  int get totalItemsCount => lines.length;
  double get totalQty => lines.fold(0.0, (a, b) => a + b.qty);

  CartState copyWith({
    List<CartLine>? lines,
    double? billDiscount,
    bool? isInterstate,
    String? docType,
    PartyAccount? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      billDiscount: billDiscount ?? this.billDiscount,
      isInterstate: isInterstate ?? this.isInterstate,
      docType: docType ?? this.docType,
      selectedCustomer: clearCustomer
          ? null
          : (selectedCustomer ?? this.selectedCustomer),
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  CartNotifier() : super(const CartState());

  void addProduct(ProductItem p) {
    final idx = state.lines.indexWhere((l) => l.product.id == p.id);
    if (idx >= 0) {
      final updated = [...state.lines];
      updated[idx] = updated[idx].copyWith(qty: updated[idx].qty + 1);
      state = state.copyWith(lines: updated);
    } else {
      state = state.copyWith(
        lines: [
          ...state.lines,
          CartLine(product: p, qty: 1),
        ],
      );
    }
  }

  void updateQty(String productId, double qty) {
    if (qty <= 0) {
      removeProduct(productId);
      return;
    }
    state = state.copyWith(
      lines: [
        for (final l in state.lines)
          if (l.product.id == productId) l.copyWith(qty: qty) else l,
      ],
    );
  }

  void togglePackMode(String productId) {
    state = state.copyWith(
      lines: [
        for (final l in state.lines)
          if (l.product.id == productId)
            l.copyWith(sellByPack: !l.sellByPack)
          else
            l,
      ],
    );
  }

  void updateLineDiscount(String productId, double discount) {
    state = state.copyWith(
      lines: [
        for (final l in state.lines)
          if (l.product.id == productId)
            l.copyWith(discountAmount: max(0, discount))
          else
            l,
      ],
    );
  }

  void removeProduct(String productId) {
    state = state.copyWith(
      lines: state.lines.where((l) => l.product.id != productId).toList(),
    );
  }

  void setBillDiscount(double d) =>
      state = state.copyWith(billDiscount: max(0, d));
  void setInterstate(bool v) => state = state.copyWith(isInterstate: v);
  void setDocType(String t) => state = state.copyWith(docType: t);
  void selectCustomer(PartyAccount? c) => state = c == null
      ? state.copyWith(clearCustomer: true)
      : state.copyWith(selectedCustomer: c);
  void clear() => state = const CartState();
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>(
  (ref) => CartNotifier(),
);

final cartTotalsProvider = Provider<CartTotals>((ref) {
  final cart = ref.watch(cartProvider);
  final biz = ref.watch(businessProvider).valueOrNull;
  final mode = biz?.taxMode ?? TaxMode.indiaGst;

  double subtotal = 0;
  double lineDiscounts = 0;
  double cgstTotal = 0;
  double sgstTotal = 0;
  double igstTotal = 0;
  double sumLines = 0;
  final lineTaxes = <ComputedLineTax>[];

  for (final l in cart.lines) {
    final gross = max(0.0, l.qty * l.unitPrice - l.discountAmount);
    final rate = mode == TaxMode.none
        ? 0.0
        : (l.product.taxRate + l.product.cessRate);
    double taxable;
    if (rate <= 0) {
      taxable = _round2(gross);
      lineTaxes.add(
        ComputedLineTax(
          taxableValue: taxable,
          cgst: 0,
          sgst: 0,
          igst: 0,
          cess: 0,
          totalTax: 0,
          lineTotal: taxable,
        ),
      );
      subtotal += taxable;
      lineDiscounts += l.discountAmount;
      sumLines += taxable;
      continue;
    }

    taxable = l.product.taxInclusive ? gross / (1.0 + rate / 100.0) : gross;
    final mainTax = taxable * (l.product.taxRate / 100.0);
    final cess = _round2(taxable * (l.product.cessRate / 100.0));
    double cgst = 0;
    double sgst = 0;
    double igst = 0;
    if (mode == TaxMode.indiaGst && !cart.isInterstate) {
      cgst = _round2(mainTax / 2.0);
      sgst = _round2(mainTax) - cgst;
    } else {
      igst = _round2(mainTax);
    }
    final totalTax = _round2(cgst + sgst + igst + cess);
    final taxableR = _round2(taxable);
    final lineTotal = l.product.taxInclusive
        ? _round2(gross)
        : _round2(taxableR + totalTax);

    lineTaxes.add(
      ComputedLineTax(
        taxableValue: taxableR,
        cgst: cgst,
        sgst: sgst,
        igst: igst,
        cess: cess,
        totalTax: totalTax,
        lineTotal: lineTotal,
      ),
    );

    subtotal += taxableR;
    lineDiscounts += l.discountAmount;
    cgstTotal += cgst;
    sgstTotal += sgst;
    igstTotal += igst;
    sumLines += lineTotal;
  }

  final rawTotal = max(0.0, sumLines - cart.billDiscount);
  final roundedTotal = rawTotal.roundToDouble();
  final roundOff = _round2(roundedTotal - rawTotal);

  return CartTotals(
    lineTaxes: lineTaxes,
    subtotal: _round2(subtotal),
    discountTotal: _round2(lineDiscounts + cart.billDiscount),
    cgstTotal: _round2(cgstTotal),
    sgstTotal: _round2(sgstTotal),
    igstTotal: _round2(igstTotal),
    taxTotal: _round2(cgstTotal + sgstTotal + igstTotal),
    roundOff: roundOff,
    grandTotal: _round2(roundedTotal),
  );
});
