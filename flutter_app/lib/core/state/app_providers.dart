import 'dart:convert';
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

Future<void> setAppThemeMode(WidgetRef ref, ThemeMode mode) async {
  ref.read(themeModeProvider.notifier).state = mode;
  final raw = switch (mode) {
    ThemeMode.dark => 'dark',
    ThemeMode.system => 'system',
    ThemeMode.light => 'light',
  };
  await ref.read(khataDbProvider).setKv('app_theme_mode', raw);
}

final themeBootProvider = FutureProvider<void>((ref) async {
  final saved = await ref.read(khataDbProvider).getKv('app_theme_mode');
  if (saved == 'dark') {
    ref.read(themeModeProvider.notifier).state = ThemeMode.dark;
  } else if (saved == 'system') {
    ref.read(themeModeProvider.notifier).state = ThemeMode.system;
  } else if (saved == 'light') {
    ref.read(themeModeProvider.notifier).state = ThemeMode.light;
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
  final List<AdditionalCharge> extraCharges;
  final double billDiscount;
  final bool isInterstate;
  final String billMode; // 'retail' | 'invoice'
  final String docType; // 'invoice' | 'estimate' | 'challan'
  final PartyAccount? selectedCustomer;

  const CartState({
    this.lines = const [],
    this.extraCharges = const [],
    this.billDiscount = 0,
    this.isInterstate = false,
    this.billMode = 'retail',
    this.docType = 'invoice',
    this.selectedCustomer,
  });

  int get totalItemsCount => lines.length;
  double get totalQty => lines.fold(0.0, (a, b) => a + b.qty);

  CartState copyWith({
    List<CartLine>? lines,
    List<AdditionalCharge>? extraCharges,
    double? billDiscount,
    bool? isInterstate,
    String? billMode,
    String? docType,
    PartyAccount? selectedCustomer,
    bool clearCustomer = false,
  }) {
    return CartState(
      lines: lines ?? this.lines,
      extraCharges: extraCharges ?? this.extraCharges,
      billDiscount: billDiscount ?? this.billDiscount,
      isInterstate: isInterstate ?? this.isInterstate,
      billMode: billMode ?? this.billMode,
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
  void addExtraCharge(String label, double amount) {
    if (amount <= 0) return;
    final cleanLabel = label.trim().isEmpty ? 'Other charges' : label.trim();
    final id = '${DateTime.now().microsecondsSinceEpoch}';
    state = state.copyWith(
      extraCharges: [
        ...state.extraCharges,
        AdditionalCharge(id: id, label: cleanLabel, amount: amount),
      ],
    );
  }

  void removeExtraCharge(String id) {
    state = state.copyWith(
      extraCharges: state.extraCharges.where((c) => c.id != id).toList(),
    );
  }

  void setBillMode(String m) =>
      state = state.copyWith(billMode: m, docType: 'invoice');
  void setInterstate(bool v) => state = state.copyWith(isInterstate: v);
  void setDocType(String t) => state = state.copyWith(docType: t);
  void selectCustomer(PartyAccount? c) => state = c == null
      ? state.copyWith(clearCustomer: true)
      : state.copyWith(selectedCustomer: c);
  void restoreCart(CartState held) => state = held;
  void clear() => state = const CartState();
}

class HeldCartEntry {
  final String id;
  final int heldAt;
  final CartState cart;
  final double totalAmount;

  const HeldCartEntry({
    required this.id,
    required this.heldAt,
    required this.cart,
    required this.totalAmount,
  });
}

class HeldCartsNotifier extends StateNotifier<List<HeldCartEntry>> {
  HeldCartsNotifier() : super(const []);

  void parkCart(CartState cart, double totalAmount) {
    if (cart.lines.isEmpty) return;
    final entry = HeldCartEntry(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      heldAt: DateTime.now().millisecondsSinceEpoch,
      cart: cart,
      totalAmount: totalAmount,
    );
    state = [entry, ...state];
  }

  void removeHeld(String id) {
    state = state.where((e) => e.id != id).toList();
  }
}

final heldCartsProvider =
    StateNotifierProvider<HeldCartsNotifier, List<HeldCartEntry>>(
      (ref) => HeldCartsNotifier(),
    );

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

  final extraSum = _round2(
    cart.extraCharges.fold<double>(0.0, (a, b) => a + b.amount),
  );
  final rawTotal = max(0.0, sumLines + extraSum - cart.billDiscount);
  final roundedTotal = rawTotal.roundToDouble();
  final roundOff = _round2(roundedTotal - rawTotal);

  return CartTotals(
    lineTaxes: lineTaxes,
    subtotal: _round2(subtotal),
    extraChargesTotal: extraSum,
    discountTotal: _round2(lineDiscounts + cart.billDiscount),
    cgstTotal: _round2(cgstTotal),
    sgstTotal: _round2(sgstTotal),
    igstTotal: _round2(igstTotal),
    taxTotal: _round2(cgstTotal + sgstTotal + igstTotal),
    roundOff: roundOff,
    grandTotal: _round2(roundedTotal),
  );
});

// --- Phase 4 Providers: Manage Hub Features ---

void invalidateAllBusinessData(WidgetRef ref) {
  ref.invalidate(businessProvider);
  ref.invalidate(allBusinessesProvider);
  ref.invalidate(businessNicheProvider);
  ref.invalidate(productsProvider);
  ref.invalidate(partiesProvider);
  ref.invalidate(invoicesProvider);
  ref.invalidate(expensesProvider);
  ref.invalidate(purchaseOrdersProvider);
  ref.invalidate(offersProvider);
  ref.invalidate(staffPinsProvider);
  ref.invalidate(staffMembersProvider);
  ref.invalidate(activityLogsProvider);
  ref.invalidate(recycleBinProvider);
  ref.invalidate(bankAccountsProvider);
  ref.invalidate(bankTransactionsProvider);
  ref.invalidate(dayClosingsProvider);
  ref.invalidate(accountProfileProvider);
  ref.invalidate(planSettingsProvider);
}

class AccountProfileNotifier extends AsyncNotifier<AccountProfile> {
  @override
  Future<AccountProfile> build() async {
    final raw = await ref.read(khataDbProvider).getKv('account_profile_json');
    return AccountProfile.fromJson(raw);
  }

  Future<void> save(AccountProfile profile) async {
    await ref
        .read(khataDbProvider)
        .setKv('account_profile_json', profile.toJson());
    state = AsyncData(profile);
  }
}

final accountProfileProvider =
    AsyncNotifierProvider<AccountProfileNotifier, AccountProfile>(
      AccountProfileNotifier.new,
    );

class PlanSettingsNotifier extends AsyncNotifier<PlanSettings> {
  @override
  Future<PlanSettings> build() async {
    final raw = await ref.read(khataDbProvider).getKv('plan_settings_json');
    return PlanSettings.fromJson(raw);
  }

  Future<void> save(PlanSettings settings) async {
    await ref
        .read(khataDbProvider)
        .setKv('plan_settings_json', settings.toJson());
    state = AsyncData(settings);
  }
}

final planSettingsProvider =
    AsyncNotifierProvider<PlanSettingsNotifier, PlanSettings>(
      PlanSettingsNotifier.new,
    );

class StaffMembersNotifier extends AsyncNotifier<List<StaffMember>> {
  @override
  Future<List<StaffMember>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadStaffMembers(biz.id);
  }

  Future<void> saveStaff(StaffMember member, {String? newRawPin}) async {
    await ref
        .read(khataDbProvider)
        .saveStaffMember(member, newRawPin: newRawPin);
    ref.invalidateSelf();
    ref.invalidate(activityLogsProvider);
  }

  Future<void> deleteStaff(String id) async {
    await ref.read(khataDbProvider).deleteStaffMember(id);
    ref.invalidateSelf();
    ref.invalidate(recycleBinProvider);
    ref.invalidate(activityLogsProvider);
  }
}

final staffMembersProvider =
    AsyncNotifierProvider<StaffMembersNotifier, List<StaffMember>>(
      StaffMembersNotifier.new,
    );

final activityLogsProvider = FutureProvider<List<ActivityLogEntry>>((
  ref,
) async {
  final biz = await ref.watch(businessProvider.future);
  return ref.read(khataDbProvider).loadActivityLogs(biz.id);
});

class RecycleBinNotifier extends AsyncNotifier<List<RecycleBinEntry>> {
  @override
  Future<List<RecycleBinEntry>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadRecycleBin(biz.id);
  }

  Future<String?> restore(String binId) async {
    final entityType = await ref
        .read(khataDbProvider)
        .restoreFromRecycleBin(binId);
    ref.invalidateSelf();
    ref.invalidate(activityLogsProvider);
    switch (entityType) {
      case 'product':
        ref.invalidate(productsProvider);
      case 'party':
        ref.invalidate(partiesProvider);
      case 'invoice':
        ref.invalidate(invoicesProvider);
      case 'expense':
        ref.invalidate(expensesProvider);
      case 'offer':
        ref.invalidate(offersProvider);
      case 'staff':
        ref.invalidate(staffMembersProvider);
    }
    return entityType;
  }

  Future<void> purge(String binId) async {
    await ref.read(khataDbProvider).purgeFromRecycleBin(binId);
    ref.invalidateSelf();
  }

  Future<void> emptyAll() async {
    final biz = await ref.read(businessProvider.future);
    await ref.read(khataDbProvider).emptyRecycleBin(biz.id);
    ref.invalidateSelf();
    ref.invalidate(activityLogsProvider);
  }
}

final recycleBinProvider =
    AsyncNotifierProvider<RecycleBinNotifier, List<RecycleBinEntry>>(
      RecycleBinNotifier.new,
    );

class BankAccountsNotifier extends AsyncNotifier<List<BankAccount>> {
  @override
  Future<List<BankAccount>> build() async {
    final biz = await ref.watch(businessProvider.future);
    return ref.read(khataDbProvider).loadBankAccounts(biz.id);
  }

  Future<void> saveAccount(BankAccount acc) async {
    await ref.read(khataDbProvider).saveBankAccount(acc);
    ref.invalidateSelf();
    ref.invalidate(activityLogsProvider);
  }

  Future<void> recordTx({
    required String accountId,
    required String txType,
    required double amount,
    required String mode,
    String note = '',
  }) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .recordBankTransaction(
          businessId: biz.id,
          accountId: accountId,
          txType: txType,
          amount: amount,
          mode: mode,
          note: note,
        );
    ref.invalidateSelf();
    ref.invalidate(bankTransactionsProvider);
    ref.invalidate(activityLogsProvider);
  }

  Future<void> transfer({
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String note = '',
  }) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .transferBetweenAccounts(
          businessId: biz.id,
          fromAccountId: fromAccountId,
          toAccountId: toAccountId,
          amount: amount,
          note: note,
        );
    ref.invalidateSelf();
    ref.invalidate(bankTransactionsProvider);
    ref.invalidate(activityLogsProvider);
  }
}

final bankAccountsProvider =
    AsyncNotifierProvider<BankAccountsNotifier, List<BankAccount>>(
      BankAccountsNotifier.new,
    );

final bankTransactionsProvider = FutureProvider<List<BankTransaction>>((
  ref,
) async {
  final biz = await ref.watch(businessProvider.future);
  return ref.read(khataDbProvider).loadBankTransactions(biz.id);
});

final dayClosingsProvider = FutureProvider<List<DayClosingRecord>>((ref) async {
  final biz = await ref.watch(businessProvider.future);
  return ref.read(khataDbProvider).loadDayClosings(biz.id);
});

class AppLockPrefsNotifier extends AsyncNotifier<AppLockPrefs> {
  @override
  Future<AppLockPrefs> build() async {
    final raw = await ref.read(khataDbProvider).getKv('app_lock_prefs_json');
    return AppLockPrefs.fromJson(raw);
  }

  Future<void> save(AppLockPrefs prefs) async {
    await ref
        .read(khataDbProvider)
        .setKv('app_lock_prefs_json', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final appLockPrefsProvider =
    AsyncNotifierProvider<AppLockPrefsNotifier, AppLockPrefs>(
      AppLockPrefsNotifier.new,
    );

class NotifPrefsNotifier extends AsyncNotifier<NotifPrefs> {
  @override
  Future<NotifPrefs> build() async {
    final raw = await ref.read(khataDbProvider).getKv('notif_prefs_json');
    return NotifPrefs.fromJson(raw);
  }

  Future<void> save(NotifPrefs prefs) async {
    await ref.read(khataDbProvider).setKv('notif_prefs_json', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final notifPrefsProvider =
    AsyncNotifierProvider<NotifPrefsNotifier, NotifPrefs>(
      NotifPrefsNotifier.new,
    );

class HardwarePrefsNotifier extends AsyncNotifier<HardwarePrefs> {
  @override
  Future<HardwarePrefs> build() async {
    final raw = await ref.read(khataDbProvider).getKv('hardware_prefs_json');
    return HardwarePrefs.fromJson(raw);
  }

  Future<void> save(HardwarePrefs prefs) async {
    await ref
        .read(khataDbProvider)
        .setKv('hardware_prefs_json', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final hardwarePrefsProvider =
    AsyncNotifierProvider<HardwarePrefsNotifier, HardwarePrefs>(
      HardwarePrefsNotifier.new,
    );

class LoyaltyPrefsNotifier extends AsyncNotifier<LoyaltyPrefs> {
  @override
  Future<LoyaltyPrefs> build() async {
    final raw = await ref.read(khataDbProvider).getKv('loyalty_prefs_json');
    return LoyaltyPrefs.fromJson(raw);
  }

  Future<void> save(LoyaltyPrefs prefs) async {
    await ref.read(khataDbProvider).setKv('loyalty_prefs_json', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final loyaltyPrefsProvider =
    AsyncNotifierProvider<LoyaltyPrefsNotifier, LoyaltyPrefs>(
      LoyaltyPrefsNotifier.new,
    );

class OnlineCatalogPrefsNotifier extends AsyncNotifier<OnlineCatalogPrefs> {
  @override
  Future<OnlineCatalogPrefs> build() async {
    final biz = await ref.watch(businessProvider.future);
    final raw = await ref
        .read(khataDbProvider)
        .getKv('online_catalog_${biz.id}');
    return OnlineCatalogPrefs.fromJson(raw);
  }

  Future<void> save(OnlineCatalogPrefs prefs) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .setKv('online_catalog_${biz.id}', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final onlineCatalogPrefsProvider =
    AsyncNotifierProvider<OnlineCatalogPrefsNotifier, OnlineCatalogPrefs>(
      OnlineCatalogPrefsNotifier.new,
    );

class StoreConnectPrefsNotifier extends AsyncNotifier<StoreConnectPrefs> {
  @override
  Future<StoreConnectPrefs> build() async {
    final biz = await ref.watch(businessProvider.future);
    final raw = await ref
        .read(khataDbProvider)
        .getKv('store_connect_${biz.id}');
    return StoreConnectPrefs.fromJson(raw);
  }

  Future<void> save(StoreConnectPrefs prefs) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .setKv('store_connect_${biz.id}', prefs.toJson());
    state = AsyncData(prefs);
  }
}

final storeConnectPrefsProvider =
    AsyncNotifierProvider<StoreConnectPrefsNotifier, StoreConnectPrefs>(
      StoreConnectPrefsNotifier.new,
    );

class ReferralsNotifier extends AsyncNotifier<List<ReferralEntry>> {
  @override
  Future<List<ReferralEntry>> build() async {
    final biz = await ref.watch(businessProvider.future);
    final raw = await ref.read(khataDbProvider).getKv('referrals_${biz.id}');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ReferralEntry.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addReferral(ReferralEntry entry) async {
    final biz = await ref.read(businessProvider.future);
    final cur = state.valueOrNull ?? await future;
    final next = [entry, ...cur];
    await ref
        .read(khataDbProvider)
        .setKv(
          'referrals_${biz.id}',
          jsonEncode(next.map((e) => e.toJson()).toList()),
        );
    if (entry.referrerPartyId != null && entry.bonusPoints > 0) {
      await ref
          .read(khataDbProvider)
          .awardLoyaltyPoints(entry.referrerPartyId!, entry.bonusPoints);
      ref.invalidate(partiesProvider);
    }
    state = AsyncData(next);
  }
}

final referralsProvider =
    AsyncNotifierProvider<ReferralsNotifier, List<ReferralEntry>>(
      ReferralsNotifier.new,
    );
