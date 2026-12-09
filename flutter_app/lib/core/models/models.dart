import 'dart:convert';

enum TaxMode { none, indiaGst, uaeVat, saudiZatca }

TaxMode taxModeFromString(String s) {
  switch (s) {
    case 'none':
      return TaxMode.none;
    case 'uae_vat':
      return TaxMode.uaeVat;
    case 'saudi_zatca':
      return TaxMode.saudiZatca;
    default:
      return TaxMode.indiaGst;
  }
}

String taxModeToString(TaxMode m) {
  switch (m) {
    case TaxMode.none:
      return 'none';
    case TaxMode.indiaGst:
      return 'india_gst';
    case TaxMode.uaeVat:
      return 'uae_vat';
    case TaxMode.saudiZatca:
      return 'saudi_zatca';
  }
}

class BusinessProfile {
  final String id;
  final String name;
  final String ownerName;
  final String phone;
  final String email;
  final String address;
  final String stateCode;
  final String gstin;
  final TaxMode taxMode;
  final String currencyCode;
  final String currencySymbol;
  final String upiId;
  final String logoPath;
  final String bankHolder;
  final String bankName;
  final String bankAccountNo;
  final String bankIfsc;
  final bool setupCompleted;

  const BusinessProfile({
    required this.id,
    required this.name,
    this.ownerName = '',
    this.phone = '',
    this.email = '',
    this.address = '',
    this.stateCode = '27',
    this.gstin = '',
    this.taxMode = TaxMode.indiaGst,
    this.currencyCode = 'INR',
    this.currencySymbol = '₹',
    this.upiId = '',
    this.logoPath = '',
    this.bankHolder = '',
    this.bankName = '',
    this.bankAccountNo = '',
    this.bankIfsc = '',
    this.setupCompleted = false,
  });

  bool get hasBankDetails =>
      bankName.trim().isNotEmpty || bankAccountNo.trim().isNotEmpty;

  String extraToJson() => jsonEncode({
    'ownerName': ownerName,
    'logoPath': logoPath,
    'bankHolder': bankHolder,
    'bankName': bankName,
    'bankAccountNo': bankAccountNo,
    'bankIfsc': bankIfsc,
  });

  static Map<String, String> parseExtraJson(String? raw) {
    if (raw == null || raw.isEmpty) return const {};
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return {
        'ownerName': (m['ownerName'] as String?) ?? '',
        'logoPath': (m['logoPath'] as String?) ?? '',
        'bankHolder': (m['bankHolder'] as String?) ?? '',
        'bankName': (m['bankName'] as String?) ?? '',
        'bankAccountNo': (m['bankAccountNo'] as String?) ?? '',
        'bankIfsc': (m['bankIfsc'] as String?) ?? '',
      };
    } catch (_) {
      return const {};
    }
  }

  BusinessProfile copyWith({
    String? name,
    String? ownerName,
    String? phone,
    String? email,
    String? address,
    String? stateCode,
    String? gstin,
    TaxMode? taxMode,
    String? currencyCode,
    String? currencySymbol,
    String? upiId,
    String? logoPath,
    String? bankHolder,
    String? bankName,
    String? bankAccountNo,
    String? bankIfsc,
    bool? setupCompleted,
  }) {
    return BusinessProfile(
      id: id,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      stateCode: stateCode ?? this.stateCode,
      gstin: gstin ?? this.gstin,
      taxMode: taxMode ?? this.taxMode,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      upiId: upiId ?? this.upiId,
      logoPath: logoPath ?? this.logoPath,
      bankHolder: bankHolder ?? this.bankHolder,
      bankName: bankName ?? this.bankName,
      bankAccountNo: bankAccountNo ?? this.bankAccountNo,
      bankIfsc: bankIfsc ?? this.bankIfsc,
      setupCompleted: setupCompleted ?? this.setupCompleted,
    );
  }
}

class PriceTier {
  final double minQty;
  final double unitPrice;
  const PriceTier({required this.minQty, required this.unitPrice});

  Map<String, dynamic> toJson() => {'minQty': minQty, 'unitPrice': unitPrice};
  factory PriceTier.fromJson(Map<String, dynamic> j) => PriceTier(
    minQty: (j['minQty'] as num).toDouble(),
    unitPrice: (j['unitPrice'] as num).toDouble(),
  );
}

class ProductItem {
  final String id;
  final String businessId;
  final String category;
  final String name;
  final String sku;
  final String barcode;
  final String hsnCode;
  final String unit;
  final String packUnit;
  final double packSize;
  final double costPrice;
  final double sellPrice;
  final double mrp;
  final double taxRate;
  final bool taxInclusive;
  final double cessRate;
  final double stockQty;
  final double lowStockAlert;
  final bool trackExpiry;
  final String expiryDate;
  final List<PriceTier> priceTiers;

  const ProductItem({
    required this.id,
    required this.businessId,
    this.category = 'General',
    required this.name,
    this.sku = '',
    this.barcode = '',
    this.hsnCode = '',
    this.unit = 'pcs',
    this.packUnit = '',
    this.packSize = 1.0,
    this.costPrice = 0.0,
    required this.sellPrice,
    this.mrp = 0.0,
    this.taxRate = 0.0,
    this.taxInclusive = true,
    this.cessRate = 0.0,
    this.stockQty = 0.0,
    this.lowStockAlert = 5.0,
    this.trackExpiry = false,
    this.expiryDate = '',
    this.priceTiers = const [],
  });

  bool get isOutOfStock => stockQty <= 0;
  bool get isLowStock => stockQty > 0 && stockQty <= lowStockAlert;

  double priceForQty(double qty) {
    double bestMin = 0;
    double chosen = sellPrice;
    for (final t in priceTiers) {
      if (qty >= t.minQty && t.minQty >= bestMin) {
        bestMin = t.minQty;
        chosen = t.unitPrice;
      }
    }
    return chosen;
  }

  String tiersJson() => jsonEncode(priceTiers.map((e) => e.toJson()).toList());

  ProductItem copyWith({
    double? costPrice,
    double? sellPrice,
    double? mrp,
    double? stockQty,
  }) {
    return ProductItem(
      id: id,
      businessId: businessId,
      category: category,
      name: name,
      sku: sku,
      barcode: barcode,
      hsnCode: hsnCode,
      unit: unit,
      packUnit: packUnit,
      packSize: packSize,
      costPrice: costPrice ?? this.costPrice,
      sellPrice: sellPrice ?? this.sellPrice,
      mrp: mrp ?? this.mrp,
      taxRate: taxRate,
      taxInclusive: taxInclusive,
      cessRate: cessRate,
      stockQty: stockQty ?? this.stockQty,
      lowStockAlert: lowStockAlert,
      trackExpiry: trackExpiry,
      expiryDate: expiryDate,
      priceTiers: priceTiers,
    );
  }
}

class CartLine {
  final ProductItem product;
  final double qty;
  final double? overridePrice;
  final double discountAmount;
  final bool sellByPack;

  const CartLine({
    required this.product,
    this.qty = 1,
    this.overridePrice,
    this.discountAmount = 0,
    this.sellByPack = false,
  });

  double get effectiveQty => sellByPack ? qty * product.packSize : qty;
  double get unitPrice => overridePrice ?? product.priceForQty(effectiveQty);

  CartLine copyWith({
    double? qty,
    double? overridePrice,
    double? discountAmount,
    bool? sellByPack,
  }) {
    return CartLine(
      product: product,
      qty: qty ?? this.qty,
      overridePrice: overridePrice ?? this.overridePrice,
      discountAmount: discountAmount ?? this.discountAmount,
      sellByPack: sellByPack ?? this.sellByPack,
    );
  }
}

class ComputedLineTax {
  final double taxableValue;
  final double cgst;
  final double sgst;
  final double igst;
  final double cess;
  final double totalTax;
  final double lineTotal;

  const ComputedLineTax({
    required this.taxableValue,
    required this.cgst,
    required this.sgst,
    required this.igst,
    required this.cess,
    required this.totalTax,
    required this.lineTotal,
  });
}

class AdditionalCharge {
  final String id;
  final String label;
  final double amount;

  const AdditionalCharge({
    required this.id,
    required this.label,
    required this.amount,
  });
}

class CartTotals {
  final List<ComputedLineTax> lineTaxes;
  final double subtotal;
  final double extraChargesTotal;
  final double discountTotal;
  final double cgstTotal;
  final double sgstTotal;
  final double igstTotal;
  final double taxTotal;
  final double roundOff;
  final double grandTotal;

  const CartTotals({
    required this.lineTaxes,
    required this.subtotal,
    this.extraChargesTotal = 0.0,
    required this.discountTotal,
    required this.cgstTotal,
    required this.sgstTotal,
    required this.igstTotal,
    required this.taxTotal,
    required this.roundOff,
    required this.grandTotal,
  });
}

class PartyAccount {
  final String id;
  final String businessId;
  final String kind; // 'customer' | 'supplier'
  final String name;
  final String phone;
  final String gstin;
  final String address;
  final double creditLimit;
  final double balance;
  final int loyaltyPoints;

  const PartyAccount({
    required this.id,
    required this.businessId,
    required this.kind,
    required this.name,
    this.phone = '',
    this.gstin = '',
    this.address = '',
    this.creditLimit = 0,
    this.balance = 0,
    this.loyaltyPoints = 0,
  });
}

class InvoiceLineRecord {
  final String productId;
  final String name;
  final String hsnCode;
  final String unit;
  final double qty;
  final double unitPrice;
  final double discountAmount;
  final double taxRate;
  final double cgst;
  final double sgst;
  final double igst;
  final double lineTotal;

  const InvoiceLineRecord({
    this.productId = '',
    required this.name,
    this.hsnCode = '',
    required this.unit,
    required this.qty,
    required this.unitPrice,
    this.discountAmount = 0,
    this.taxRate = 0,
    this.cgst = 0,
    this.sgst = 0,
    this.igst = 0,
    required this.lineTotal,
  });

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'hsnCode': hsnCode,
    'unit': unit,
    'qty': qty,
    'unitPrice': unitPrice,
    'discountAmount': discountAmount,
    'taxRate': taxRate,
    'cgst': cgst,
    'sgst': sgst,
    'igst': igst,
    'lineTotal': lineTotal,
  };
}

class InvoiceHistoryEvent {
  final String id;
  final String title;
  final String actor;
  final String
  kind; // 'added' | 'corrected' | 'credit' | 'debit' | 'cancelled' | 'returned'
  final double amount;
  final int timestamp;
  final String note;

  const InvoiceHistoryEvent({
    required this.id,
    required this.title,
    required this.actor,
    required this.kind,
    required this.amount,
    required this.timestamp,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'actor': actor,
    'kind': kind,
    'amount': amount,
    'timestamp': timestamp,
    'note': note,
  };

  factory InvoiceHistoryEvent.fromJson(Map<String, dynamic> j) {
    return InvoiceHistoryEvent(
      id: (j['id'] as String?) ?? '',
      title: (j['title'] as String?) ?? 'Updated',
      actor: (j['actor'] as String?) ?? 'Owner',
      kind: (j['kind'] as String?) ?? 'added',
      amount: (j['amount'] as num?)?.toDouble() ?? 0.0,
      timestamp: (j['timestamp'] as num?)?.toInt() ?? 0,
      note: (j['note'] as String?) ?? '',
    );
  }
}

/// Formats internal payment mode code into user-facing receipt label.
String formatPaymentLabel(String rawMode) {
  final lower = rawMode.trim().toLowerCase();
  if (lower.startsWith('split:')) {
    final parts = rawMode.substring(6).split(',');
    final labels = <String>[];
    for (final part in parts) {
      final mode = part.split('=').first.trim();
      if (mode.isNotEmpty) {
        labels.add(formatPaymentLabel(mode));
      }
    }
    return labels.isEmpty ? 'Split' : labels.join(' + ');
  }
  if (lower == 'due' || lower == 'credit' || lower == 'pay later') {
    return 'Pay Later';
  }
  if (lower == 'upi' || lower == 'qr' || lower == 'qr pay') return 'QR Pay';
  if (lower == 'bank' || lower == 'transfer') return 'Transfer';
  if (lower == 'card') return 'Card';
  if (lower == 'cash') return 'Cash';
  if (lower.isEmpty) return 'Cash';
  return rawMode[0].toUpperCase() + rawMode.substring(1);
}

/// Converts numeric invoice total to Indian-style currency words (e.g. Rupees Sixty Only).
String amountToWords(double amount, String currencyCode) {
  final unitWord = currencyCode.toUpperCase() == 'INR'
      ? 'Rupees'
      : currencyCode.toUpperCase();
  final subWord = currencyCode.toUpperCase() == 'INR' ? 'Paise' : 'Cents';
  final rounded = ((amount.abs() * 100).round());
  final whole = rounded ~/ 100;
  final frac = rounded % 100;

  if (whole == 0 && frac == 0) return '$unitWord Zero Only';

  const ones = [
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];
  const tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  String twoDigits(int n) {
    if (n < 20) return ones[n];
    final t = tens[n ~/ 10];
    final o = ones[n % 10];
    return o.isEmpty ? t : '$t $o';
  }

  String threeDigits(int n) {
    if (n < 100) return twoDigits(n);
    final h = '${ones[n ~/ 100]} Hundred';
    final rem = n % 100;
    return rem == 0 ? h : '$h ${twoDigits(rem)}';
  }

  String convertInt(int n) {
    if (n == 0) return 'Zero';
    final parts = <String>[];
    final crore = n ~/ 10000000;
    var rem = n % 10000000;
    final lakh = rem ~/ 100000;
    rem = rem % 100000;
    final thousand = rem ~/ 1000;
    rem = rem % 1000;
    if (crore > 0) parts.add('${convertInt(crore)} Crore');
    if (lakh > 0) parts.add('${twoDigits(lakh)} Lakh');
    if (thousand > 0) parts.add('${twoDigits(thousand)} Thousand');
    if (rem > 0) parts.add(threeDigits(rem));
    return parts.join(' ');
  }

  final buf = StringBuffer('$unitWord ${convertInt(whole)}');
  if (frac > 0) {
    buf.write(' and ${twoDigits(frac)} $subWord');
  }
  buf.write(' Only');
  return buf.toString();
}

class InvoiceRecord {
  final String id;
  final String businessId;
  final String docType; // 'invoice' | 'estimate' | 'challan' | 'return'
  final String billNo;
  final String? partyId;
  final String partyName;
  final double subtotal;
  final double discountTotal;
  final double taxTotal;
  final double roundOff;
  final double grandTotal;
  final double paidAmount;
  final double dueAmount;
  final String status; // 'paid' | 'partial' | 'unpaid'
  final String paymentModes;
  final int createdAt;
  final List<InvoiceLineRecord> items;

  const InvoiceRecord({
    required this.id,
    required this.businessId,
    required this.docType,
    required this.billNo,
    this.partyId,
    required this.partyName,
    required this.subtotal,
    required this.discountTotal,
    required this.taxTotal,
    required this.roundOff,
    required this.grandTotal,
    required this.paidAmount,
    required this.dueAmount,
    required this.status,
    required this.paymentModes,
    required this.createdAt,
    this.items = const [],
  });
}

/// Optional B2B / Estimate metadata attached to an invoice or quote.
class InvoiceExtraMeta {
  final int? invoiceDateMs;
  final int? dueDateMs;
  final String poNumber;
  final String vehicleNo;
  final String transporter;
  final bool reverseCharge;
  final String shipToName;
  final String shipToAddress;
  final int validDays; // 7, 15, 30, or 0 for No limit
  final String notes;
  final String terms;
  final String signatureText;
  final List<String> attachments;

  const InvoiceExtraMeta({
    this.invoiceDateMs,
    this.dueDateMs,
    this.poNumber = '',
    this.vehicleNo = '',
    this.transporter = '',
    this.reverseCharge = false,
    this.shipToName = '',
    this.shipToAddress = '',
    this.validDays = 15,
    this.notes = '',
    this.terms = '',
    this.signatureText = '',
    this.attachments = const [],
  });

  bool get isEmpty =>
      invoiceDateMs == null &&
      dueDateMs == null &&
      poNumber.trim().isEmpty &&
      vehicleNo.trim().isEmpty &&
      transporter.trim().isEmpty &&
      !reverseCharge &&
      shipToName.trim().isEmpty &&
      shipToAddress.trim().isEmpty &&
      notes.trim().isEmpty &&
      terms.trim().isEmpty &&
      signatureText.trim().isEmpty &&
      attachments.isEmpty;

  InvoiceExtraMeta copyWith({
    int? invoiceDateMs,
    int? dueDateMs,
    bool clearDueDate = false,
    String? poNumber,
    String? vehicleNo,
    String? transporter,
    bool? reverseCharge,
    String? shipToName,
    String? shipToAddress,
    int? validDays,
    String? notes,
    String? terms,
    String? signatureText,
    List<String>? attachments,
  }) {
    return InvoiceExtraMeta(
      invoiceDateMs: invoiceDateMs ?? this.invoiceDateMs,
      dueDateMs: clearDueDate ? null : (dueDateMs ?? this.dueDateMs),
      poNumber: poNumber ?? this.poNumber,
      vehicleNo: vehicleNo ?? this.vehicleNo,
      transporter: transporter ?? this.transporter,
      reverseCharge: reverseCharge ?? this.reverseCharge,
      shipToName: shipToName ?? this.shipToName,
      shipToAddress: shipToAddress ?? this.shipToAddress,
      validDays: validDays ?? this.validDays,
      notes: notes ?? this.notes,
      terms: terms ?? this.terms,
      signatureText: signatureText ?? this.signatureText,
      attachments: attachments ?? this.attachments,
    );
  }

  Map<String, dynamic> toJson() => {
    if (invoiceDateMs != null) 'invoiceDateMs': invoiceDateMs,
    if (dueDateMs != null) 'dueDateMs': dueDateMs,
    if (poNumber.isNotEmpty) 'poNumber': poNumber,
    if (vehicleNo.isNotEmpty) 'vehicleNo': vehicleNo,
    if (transporter.isNotEmpty) 'transporter': transporter,
    if (reverseCharge) 'reverseCharge': true,
    if (shipToName.isNotEmpty) 'shipToName': shipToName,
    if (shipToAddress.isNotEmpty) 'shipToAddress': shipToAddress,
    'validDays': validDays,
    if (notes.isNotEmpty) 'notes': notes,
    if (terms.isNotEmpty) 'terms': terms,
    if (signatureText.isNotEmpty) 'signatureText': signatureText,
    if (attachments.isNotEmpty) 'attachments': attachments,
  };

  String toJsonString() => jsonEncode(toJson());

  factory InvoiceExtraMeta.fromJsonString(String? raw) {
    if (raw == null || raw.isEmpty) return const InvoiceExtraMeta();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return InvoiceExtraMeta(
        invoiceDateMs: (m['invoiceDateMs'] as num?)?.toInt(),
        dueDateMs: (m['dueDateMs'] as num?)?.toInt(),
        poNumber: (m['poNumber'] as String?) ?? '',
        vehicleNo: (m['vehicleNo'] as String?) ?? '',
        transporter: (m['transporter'] as String?) ?? '',
        reverseCharge: m['reverseCharge'] == true,
        shipToName: (m['shipToName'] as String?) ?? '',
        shipToAddress: (m['shipToAddress'] as String?) ?? '',
        validDays: (m['validDays'] as num?)?.toInt() ?? 15,
        notes: (m['notes'] as String?) ?? '',
        terms: (m['terms'] as String?) ?? '',
        signatureText: (m['signatureText'] as String?) ?? '',
        attachments: ((m['attachments'] as List<dynamic>?) ?? const [])
            .map((e) => e.toString())
            .toList(),
      );
    } catch (_) {
      return const InvoiceExtraMeta();
    }
  }
}

class ExpenseRecord {
  final String id;
  final String businessId;
  final String category;
  final double amount;
  final String mode;
  final String note;
  final int createdAt;

  const ExpenseRecord({
    required this.id,
    required this.businessId,
    required this.category,
    required this.amount,
    required this.mode,
    this.note = '',
    required this.createdAt,
  });
}

class PurchaseOrderItem {
  final String productId;
  final String name;
  final String unit;
  final double qty;
  final double costPrice;

  const PurchaseOrderItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.qty,
    required this.costPrice,
  });

  double get lineTotal => qty * costPrice;

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'unit': unit,
    'qty': qty,
    'costPrice': costPrice,
  };

  factory PurchaseOrderItem.fromJson(Map<String, dynamic> j) =>
      PurchaseOrderItem(
        productId: j['productId'] as String,
        name: j['name'] as String,
        unit: (j['unit'] ?? 'pcs') as String,
        qty: (j['qty'] as num).toDouble(),
        costPrice: (j['costPrice'] as num).toDouble(),
      );
}

class PurchaseOrderRecord {
  final String id;
  final String businessId;
  final String poNumber;
  final String? supplierId;
  final String supplierName;
  final String status; // 'ordered' | 'received'
  final double totalAmount;
  final double paidAmount;
  final List<PurchaseOrderItem> items;
  final int createdAt;

  const PurchaseOrderRecord({
    required this.id,
    required this.businessId,
    required this.poNumber,
    this.supplierId,
    required this.supplierName,
    required this.status,
    required this.totalAmount,
    required this.paidAmount,
    required this.items,
    required this.createdAt,
  });
}

class OfferRule {
  final String id;
  final String businessId;
  final String title;
  final String kind; // 'pct_off' | 'min_bill_pct' | 'bogo'
  final double discountPct;
  final double minBillAmount;
  final bool isActive;

  const OfferRule({
    required this.id,
    required this.businessId,
    required this.title,
    required this.kind,
    this.discountPct = 0,
    this.minBillAmount = 0,
    this.isActive = true,
  });
}

class StaffPinEntry {
  final String id;
  final String businessId;
  final String name;
  final String role; // 'owner' | 'manager' | 'cashier'
  final String pinHash;
  final bool isActive;

  const StaffPinEntry({
    required this.id,
    required this.businessId,
    required this.name,
    required this.role,
    required this.pinHash,
    this.isActive = true,
  });
}

class TaxSlabSummary {
  final double rate;
  double taxableValue = 0;
  double cgst = 0;
  double sgst = 0;
  double igst = 0;
  double get totalTax => cgst + sgst + igst;

  TaxSlabSummary(this.rate);
}

class HsnSummaryRow {
  final String hsnCode;
  double qty = 0;
  double taxableValue = 0;
  double totalTax = 0;

  HsnSummaryRow(this.hsnCode);
}

class AccountProfile {
  final String name;
  final String email;
  final String phone;

  const AccountProfile({
    this.name = 'Account',
    this.email = '',
    this.phone = '',
  });

  AccountProfile copyWith({String? name, String? email, String? phone}) {
    return AccountProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
    );
  }

  String toJson() => jsonEncode({'name': name, 'email': email, 'phone': phone});

  factory AccountProfile.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const AccountProfile();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return AccountProfile(
        name: (m['name'] as String?) ?? 'Account',
        email: (m['email'] as String?) ?? '',
        phone: (m['phone'] as String?) ?? '',
      );
    } catch (_) {
      return const AccountProfile();
    }
  }
}

class StaffMember {
  final String id;
  final String businessId;
  final String name;
  final String phone;
  final String role; // 'owner' | 'manager' | 'cashier' | 'helper'
  final String salaryType; // 'monthly' | 'daily'
  final double salaryAmount;
  final String pinHash;
  final bool isActive;
  final int joinedAt;

  const StaffMember({
    required this.id,
    required this.businessId,
    required this.name,
    this.phone = '',
    this.role = 'cashier',
    this.salaryType = 'monthly',
    this.salaryAmount = 0,
    this.pinHash = '',
    this.isActive = true,
    required this.joinedAt,
  });
}

class StaffAttendanceRecord {
  final String id;
  final String businessId;
  final String staffId;
  final String dateKey; // YYYY-MM-DD
  final String status; // 'present' | 'half_day' | 'absent' | 'leave'
  final String note;
  final int updatedAt;

  const StaffAttendanceRecord({
    required this.id,
    required this.businessId,
    required this.staffId,
    required this.dateKey,
    required this.status,
    this.note = '',
    required this.updatedAt,
  });
}

class ActivityLogEntry {
  final String id;
  final String businessId;
  final String category;
  final String title;
  final String detail;
  final String actor;
  final int createdAt;

  const ActivityLogEntry({
    required this.id,
    required this.businessId,
    required this.category,
    required this.title,
    this.detail = '',
    this.actor = 'Owner',
    required this.createdAt,
  });
}

class RecycleBinEntry {
  final String id;
  final String businessId;
  final String
  entityType; // 'product' | 'party' | 'invoice' | 'expense' | 'offer' | 'staff'
  final String entityId;
  final String title;
  final String subtitle;
  final String payloadJson;
  final int deletedAt;

  const RecycleBinEntry({
    required this.id,
    required this.businessId,
    required this.entityType,
    required this.entityId,
    required this.title,
    this.subtitle = '',
    required this.payloadJson,
    required this.deletedAt,
  });
}

class BankAccount {
  final String id;
  final String businessId;
  final String name;
  final String kind; // 'cash' | 'bank' | 'upi'
  final String accountNo;
  final String ifsc;
  final double openingBalance;
  final double currentBalance;
  final int createdAt;

  const BankAccount({
    required this.id,
    required this.businessId,
    required this.name,
    required this.kind,
    this.accountNo = '',
    this.ifsc = '',
    this.openingBalance = 0,
    this.currentBalance = 0,
    required this.createdAt,
  });
}

class BankTransaction {
  final String id;
  final String businessId;
  final String accountId;
  final String txType; // 'in' | 'out' | 'transfer_in' | 'transfer_out'
  final double amount;
  final String mode;
  final String note;
  final int createdAt;

  const BankTransaction({
    required this.id,
    required this.businessId,
    required this.accountId,
    required this.txType,
    required this.amount,
    this.mode = 'bank',
    this.note = '',
    required this.createdAt,
  });
}

class DayClosingRecord {
  final String id;
  final String businessId;
  final String closingDate;
  final double openingCash;
  final double expectedCash;
  final double countedCash;
  final double difference;
  final int createdAt;

  const DayClosingRecord({
    required this.id,
    required this.businessId,
    required this.closingDate,
    required this.openingCash,
    required this.expectedCash,
    required this.countedCash,
    required this.difference,
    required this.createdAt,
  });
}

class AppLockPrefs {
  final bool lockOnLaunch;
  final bool requirePinSettings;
  final bool requirePinReports;
  final bool requirePinDelete;

  const AppLockPrefs({
    this.lockOnLaunch = false,
    this.requirePinSettings = false,
    this.requirePinReports = false,
    this.requirePinDelete = false,
  });

  AppLockPrefs copyWith({
    bool? lockOnLaunch,
    bool? requirePinSettings,
    bool? requirePinReports,
    bool? requirePinDelete,
  }) {
    return AppLockPrefs(
      lockOnLaunch: lockOnLaunch ?? this.lockOnLaunch,
      requirePinSettings: requirePinSettings ?? this.requirePinSettings,
      requirePinReports: requirePinReports ?? this.requirePinReports,
      requirePinDelete: requirePinDelete ?? this.requirePinDelete,
    );
  }

  String toJson() => jsonEncode({
    'lockOnLaunch': lockOnLaunch,
    'requirePinSettings': requirePinSettings,
    'requirePinReports': requirePinReports,
    'requirePinDelete': requirePinDelete,
  });

  factory AppLockPrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const AppLockPrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return AppLockPrefs(
        lockOnLaunch: (m['lockOnLaunch'] as bool?) ?? false,
        requirePinSettings: (m['requirePinSettings'] as bool?) ?? false,
        requirePinReports: (m['requirePinReports'] as bool?) ?? false,
        requirePinDelete: (m['requirePinDelete'] as bool?) ?? false,
      );
    } catch (_) {
      return const AppLockPrefs();
    }
  }
}

class NotifPrefs {
  final bool lowStock;
  final bool expiry;
  final int expiryDays;
  final bool dues;
  final bool closeDayReminder;

  const NotifPrefs({
    this.lowStock = true,
    this.expiry = true,
    this.expiryDays = 30,
    this.dues = true,
    this.closeDayReminder = true,
  });

  NotifPrefs copyWith({
    bool? lowStock,
    bool? expiry,
    int? expiryDays,
    bool? dues,
    bool? closeDayReminder,
  }) {
    return NotifPrefs(
      lowStock: lowStock ?? this.lowStock,
      expiry: expiry ?? this.expiry,
      expiryDays: expiryDays ?? this.expiryDays,
      dues: dues ?? this.dues,
      closeDayReminder: closeDayReminder ?? this.closeDayReminder,
    );
  }

  String toJson() => jsonEncode({
    'lowStock': lowStock,
    'expiry': expiry,
    'expiryDays': expiryDays,
    'dues': dues,
    'closeDayReminder': closeDayReminder,
  });

  factory NotifPrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const NotifPrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return NotifPrefs(
        lowStock: (m['lowStock'] as bool?) ?? true,
        expiry: (m['expiry'] as bool?) ?? true,
        expiryDays: (m['expiryDays'] as num?)?.toInt() ?? 30,
        dues: (m['dues'] as bool?) ?? true,
        closeDayReminder: (m['closeDayReminder'] as bool?) ?? true,
      );
    } catch (_) {
      return const NotifPrefs();
    }
  }
}

class HardwarePrefs {
  final bool scannerBeep;
  final bool usbHidMode;
  final bool scaleEnabled;
  final int scaleBaud;
  final String scalePrefix;
  final String btPrinterName;

  const HardwarePrefs({
    this.scannerBeep = true,
    this.usbHidMode = true,
    this.scaleEnabled = false,
    this.scaleBaud = 9600,
    this.scalePrefix = '20',
    this.btPrinterName = '',
  });

  HardwarePrefs copyWith({
    bool? scannerBeep,
    bool? usbHidMode,
    bool? scaleEnabled,
    int? scaleBaud,
    String? scalePrefix,
    String? btPrinterName,
  }) {
    return HardwarePrefs(
      scannerBeep: scannerBeep ?? this.scannerBeep,
      usbHidMode: usbHidMode ?? this.usbHidMode,
      scaleEnabled: scaleEnabled ?? this.scaleEnabled,
      scaleBaud: scaleBaud ?? this.scaleBaud,
      scalePrefix: scalePrefix ?? this.scalePrefix,
      btPrinterName: btPrinterName ?? this.btPrinterName,
    );
  }

  String toJson() => jsonEncode({
    'scannerBeep': scannerBeep,
    'usbHidMode': usbHidMode,
    'scaleEnabled': scaleEnabled,
    'scaleBaud': scaleBaud,
    'scalePrefix': scalePrefix,
    'btPrinterName': btPrinterName,
  });

  factory HardwarePrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const HardwarePrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return HardwarePrefs(
        scannerBeep: (m['scannerBeep'] as bool?) ?? true,
        usbHidMode: (m['usbHidMode'] as bool?) ?? true,
        scaleEnabled: (m['scaleEnabled'] as bool?) ?? false,
        scaleBaud: (m['scaleBaud'] as num?)?.toInt() ?? 9600,
        scalePrefix: (m['scalePrefix'] as String?) ?? '20',
        btPrinterName: (m['btPrinterName'] as String?) ?? '',
      );
    } catch (_) {
      return const HardwarePrefs();
    }
  }
}

class LoyaltyPrefs {
  final int pointsPerHundred;
  final double redeemValuePerPoint;
  final int minRedeemPoints;

  const LoyaltyPrefs({
    this.pointsPerHundred = 1,
    this.redeemValuePerPoint = 1.0,
    this.minRedeemPoints = 10,
  });

  LoyaltyPrefs copyWith({
    int? pointsPerHundred,
    double? redeemValuePerPoint,
    int? minRedeemPoints,
  }) {
    return LoyaltyPrefs(
      pointsPerHundred: pointsPerHundred ?? this.pointsPerHundred,
      redeemValuePerPoint: redeemValuePerPoint ?? this.redeemValuePerPoint,
      minRedeemPoints: minRedeemPoints ?? this.minRedeemPoints,
    );
  }

  String toJson() => jsonEncode({
    'pointsPerHundred': pointsPerHundred,
    'redeemValuePerPoint': redeemValuePerPoint,
    'minRedeemPoints': minRedeemPoints,
  });

  factory LoyaltyPrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const LoyaltyPrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return LoyaltyPrefs(
        pointsPerHundred: (m['pointsPerHundred'] as num?)?.toInt() ?? 1,
        redeemValuePerPoint:
            (m['redeemValuePerPoint'] as num?)?.toDouble() ?? 1.0,
        minRedeemPoints: (m['minRedeemPoints'] as num?)?.toInt() ?? 10,
      );
    } catch (_) {
      return const LoyaltyPrefs();
    }
  }
}

class OnlineCatalogPrefs {
  final bool enabled;
  final String tagline;
  final String whatsapp;
  final String deliveryNote;
  final List<String> hiddenProductIds;

  const OnlineCatalogPrefs({
    this.enabled = true,
    this.tagline =
        'Fresh stock & best local prices — order directly on WhatsApp!',
    this.whatsapp = '',
    this.deliveryNote = 'Store pickup & local delivery available',
    this.hiddenProductIds = const [],
  });

  OnlineCatalogPrefs copyWith({
    bool? enabled,
    String? tagline,
    String? whatsapp,
    String? deliveryNote,
    List<String>? hiddenProductIds,
  }) {
    return OnlineCatalogPrefs(
      enabled: enabled ?? this.enabled,
      tagline: tagline ?? this.tagline,
      whatsapp: whatsapp ?? this.whatsapp,
      deliveryNote: deliveryNote ?? this.deliveryNote,
      hiddenProductIds: hiddenProductIds ?? this.hiddenProductIds,
    );
  }

  String toJson() => jsonEncode({
    'enabled': enabled,
    'tagline': tagline,
    'whatsapp': whatsapp,
    'deliveryNote': deliveryNote,
    'hiddenProductIds': hiddenProductIds,
  });

  factory OnlineCatalogPrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const OnlineCatalogPrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return OnlineCatalogPrefs(
        enabled: (m['enabled'] as bool?) ?? true,
        tagline:
            (m['tagline'] as String?) ??
            'Fresh stock & best local prices — order directly on WhatsApp!',
        whatsapp: (m['whatsapp'] as String?) ?? '',
        deliveryNote:
            (m['deliveryNote'] as String?) ??
            'Store pickup & local delivery available',
        hiddenProductIds: ((m['hiddenProductIds'] as List<dynamic>?) ?? [])
            .map((e) => e.toString())
            .toList(),
      );
    } catch (_) {
      return const OnlineCatalogPrefs();
    }
  }
}

class StoreConnectPrefs {
  final String wooUrl;
  final String wooKey;
  final String wooSecret;
  final String shopifyDomain;
  final String shopifyToken;
  final String sheetUrl;

  const StoreConnectPrefs({
    this.wooUrl = '',
    this.wooKey = '',
    this.wooSecret = '',
    this.shopifyDomain = '',
    this.shopifyToken = '',
    this.sheetUrl = '',
  });

  StoreConnectPrefs copyWith({
    String? wooUrl,
    String? wooKey,
    String? wooSecret,
    String? shopifyDomain,
    String? shopifyToken,
    String? sheetUrl,
  }) {
    return StoreConnectPrefs(
      wooUrl: wooUrl ?? this.wooUrl,
      wooKey: wooKey ?? this.wooKey,
      wooSecret: wooSecret ?? this.wooSecret,
      shopifyDomain: shopifyDomain ?? this.shopifyDomain,
      shopifyToken: shopifyToken ?? this.shopifyToken,
      sheetUrl: sheetUrl ?? this.sheetUrl,
    );
  }

  String toJson() => jsonEncode({
    'wooUrl': wooUrl,
    'wooKey': wooKey,
    'wooSecret': wooSecret,
    'shopifyDomain': shopifyDomain,
    'shopifyToken': shopifyToken,
    'sheetUrl': sheetUrl,
  });

  factory StoreConnectPrefs.fromJson(String? raw) {
    if (raw == null || raw.isEmpty) return const StoreConnectPrefs();
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return StoreConnectPrefs(
        wooUrl: (m['wooUrl'] as String?) ?? '',
        wooKey: (m['wooKey'] as String?) ?? '',
        wooSecret: (m['wooSecret'] as String?) ?? '',
        shopifyDomain: (m['shopifyDomain'] as String?) ?? '',
        shopifyToken: (m['shopifyToken'] as String?) ?? '',
        sheetUrl: (m['sheetUrl'] as String?) ?? '',
      );
    } catch (_) {
      return const StoreConnectPrefs();
    }
  }
}

class ReferralEntry {
  final String id;
  final String? referrerPartyId;
  final String referrerName;
  final String referredName;
  final String phone;
  final int bonusPoints;
  final int createdAt;

  const ReferralEntry({
    required this.id,
    this.referrerPartyId,
    required this.referrerName,
    required this.referredName,
    this.phone = '',
    this.bonusPoints = 50,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'referrerPartyId': referrerPartyId,
    'referrerName': referrerName,
    'referredName': referredName,
    'phone': phone,
    'bonusPoints': bonusPoints,
    'createdAt': createdAt,
  };

  factory ReferralEntry.fromJson(Map<String, dynamic> m) => ReferralEntry(
    id: (m['id'] as String?) ?? '',
    referrerPartyId: m['referrerPartyId'] as String?,
    referrerName: (m['referrerName'] as String?) ?? '',
    referredName: (m['referredName'] as String?) ?? '',
    phone: (m['phone'] as String?) ?? '',
    bonusPoints: (m['bonusPoints'] as num?)?.toInt() ?? 50,
    createdAt: (m['createdAt'] as num?)?.toInt() ?? 0,
  );
}
