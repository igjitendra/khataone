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
  final String phone;
  final String email;
  final String address;
  final String stateCode;
  final String gstin;
  final TaxMode taxMode;
  final String currencyCode;
  final String currencySymbol;
  final String upiId;
  final bool setupCompleted;

  const BusinessProfile({
    required this.id,
    required this.name,
    this.phone = '',
    this.email = '',
    this.address = '',
    this.stateCode = '27',
    this.gstin = '',
    this.taxMode = TaxMode.indiaGst,
    this.currencyCode = 'INR',
    this.currencySymbol = '₹',
    this.upiId = '',
    this.setupCompleted = false,
  });

  BusinessProfile copyWith({
    String? name,
    String? phone,
    String? email,
    String? address,
    String? stateCode,
    String? gstin,
    TaxMode? taxMode,
    String? currencyCode,
    String? currencySymbol,
    String? upiId,
    bool? setupCompleted,
  }) {
    return BusinessProfile(
      id: id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      address: address ?? this.address,
      stateCode: stateCode ?? this.stateCode,
      gstin: gstin ?? this.gstin,
      taxMode: taxMode ?? this.taxMode,
      currencyCode: currencyCode ?? this.currencyCode,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      upiId: upiId ?? this.upiId,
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

class CartTotals {
  final List<ComputedLineTax> lineTaxes;
  final double subtotal;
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
