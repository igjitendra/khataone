import 'dart:convert';
import 'dart:ffi' as ffi;
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:ffi/ffi.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqf;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:uuid/uuid.dart';

import '../core/models/models.dart';

typedef _FreeStrNative = ffi.Void Function(ffi.Pointer<Utf8>);
typedef _FreeStrDart = void Function(ffi.Pointer<Utf8>);

typedef _ValidateGstinNative = ffi.Int32 Function(ffi.Pointer<Utf8>);
typedef _ValidateGstinDart = int Function(ffi.Pointer<Utf8>);

typedef _SingleArgStrNative = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);
typedef _SingleArgStrDart = ffi.Pointer<Utf8> Function(ffi.Pointer<Utf8>);

typedef _TwoArgStrNative = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
);
typedef _TwoArgStrDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
);

typedef _UpiQrNative = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  ffi.Double,
  ffi.Pointer<Utf8>,
);
typedef _UpiQrDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  double,
  ffi.Pointer<Utf8>,
);

typedef _ZatcaQrNative = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  ffi.Double,
  ffi.Double,
);
typedef _ZatcaQrDart = ffi.Pointer<Utf8> Function(
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  ffi.Pointer<Utf8>,
  double,
  double,
);

/// Direct C-ABI Rust FFI bridge (`libkhataone_core.so` / `.dylib` / `.dll`)
/// with automatic pure-Dart fallback when native binary is not yet bundled.
class RustCoreNative {
  ffi.DynamicLibrary? _lib;
  _FreeStrDart? _freeStr;
  _ValidateGstinDart? _validateGstin;
  _UpiQrDart? _buildUpiQr;
  _ZatcaQrDart? _buildZatcaQr;
  _SingleArgStrDart? _buildEscpos;
  _SingleArgStrDart? _hashPin;
  _TwoArgStrDart? _exportZstd;
  _TwoArgStrDart? _restoreZstd;

  RustCoreNative() {
    try {
      if (Platform.isAndroid || Platform.isLinux) {
        _lib = ffi.DynamicLibrary.open('libkhataone_core.so');
      } else if (Platform.isMacOS || Platform.isIOS) {
        _lib = ffi.DynamicLibrary.process();
      } else if (Platform.isWindows) {
        _lib = ffi.DynamicLibrary.open('khataone_core.dll');
      }
      final lib = _lib;
      if (lib != null) {
        _freeStr = lib.lookupFunction<_FreeStrNative, _FreeStrDart>(
          'khataone_free_string',
        );
        _validateGstin = lib
            .lookupFunction<_ValidateGstinNative, _ValidateGstinDart>(
              'khataone_validate_gstin',
            );
        _buildUpiQr = lib.lookupFunction<_UpiQrNative, _UpiQrDart>(
          'khataone_build_upi_qr',
        );
        _buildZatcaQr = lib.lookupFunction<_ZatcaQrNative, _ZatcaQrDart>(
          'khataone_build_zatca_qr',
        );
        _buildEscpos = lib
            .lookupFunction<_SingleArgStrNative, _SingleArgStrDart>(
              'khataone_build_escpos_receipt',
            );
        _hashPin = lib.lookupFunction<_SingleArgStrNative, _SingleArgStrDart>(
          'khataone_hash_pin',
        );
        _exportZstd = lib.lookupFunction<_TwoArgStrNative, _TwoArgStrDart>(
          'khataone_export_zstd_backup',
        );
        _restoreZstd = lib.lookupFunction<_TwoArgStrNative, _TwoArgStrDart>(
          'khataone_restore_zstd_backup',
        );
      }
    } catch (_) {
      _lib = null;
    }
  }

  bool get isLoaded => _lib != null;

  T? _consumeJson<T>(ffi.Pointer<Utf8> ptr) {
    if (ptr == ffi.nullptr) return null;
    try {
      final raw = ptr.toDartString();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      if (decoded['ok'] == true) {
        return decoded['data'] as T?;
      }
      return null;
    } finally {
      _freeStr?.call(ptr);
    }
  }

  bool validateGstin(String gstin) {
    final g = gstin.trim().toUpperCase();
    if (_validateGstin != null) {
      return using(
        (arena) => _validateGstin!(g.toNativeUtf8(allocator: arena)) == 1,
      );
    }
    if (g.length != 15) return false;
    return RegExp(r'^\d{2}[A-Z]{5}\d{4}[A-Z][A-Z0-9]Z[A-Z0-9]$').hasMatch(g);
  }

  String buildUpiQr(
    String upiId,
    String payeeName,
    double amount,
    String billNo,
  ) {
    if (_buildUpiQr != null) {
      final res = using(
        (arena) => _consumeJson<String>(
          _buildUpiQr!(
            upiId.toNativeUtf8(allocator: arena),
            payeeName.toNativeUtf8(allocator: arena),
            amount,
            billNo.toNativeUtf8(allocator: arena),
          ),
        ),
      );
      if (res != null) return res;
    }
    return 'upi://pay?pa=${upiId.trim()}&pn=${Uri.encodeComponent(payeeName)}&am=${amount.toStringAsFixed(2)}&cu=INR&tn=${Uri.encodeComponent(billNo)}';
  }

  String buildZatcaQr(
    String seller,
    String vatNo,
    String isoTs,
    double total,
    double vatTotal,
  ) {
    if (_buildZatcaQr != null) {
      final res = using(
        (arena) => _consumeJson<String>(
          _buildZatcaQr!(
            seller.toNativeUtf8(allocator: arena),
            vatNo.toNativeUtf8(allocator: arena),
            isoTs.toNativeUtf8(allocator: arena),
            total,
            vatTotal,
          ),
        ),
      );
      if (res != null) return res;
    }
    final bytes = <int>[];
    void addTag(int tag, String val) {
      final v = utf8.encode(val);
      final len = v.length.clamp(0, 255);
      bytes.add(tag);
      bytes.add(len);
      bytes.addAll(v.take(len));
    }

    addTag(1, seller);
    addTag(2, vatNo);
    addTag(3, isoTs);
    addTag(4, total.toStringAsFixed(2));
    addTag(5, vatTotal.toStringAsFixed(2));
    return base64Encode(bytes);
  }

  String hashPin(String pin) {
    if (_hashPin != null) {
      final res = using(
        (arena) =>
            _consumeJson<String>(_hashPin!(pin.toNativeUtf8(allocator: arena))),
      );
      if (res != null) return res;
    }
    return crypto.sha256
        .convert(utf8.encode('khataone:${pin.trim()}'))
        .toString();
  }

  List<int>? buildEscposBytesNative(Map<String, dynamic> payload) {
    if (_buildEscpos == null) return null;
    final jsonStr = jsonEncode(payload);
    final b64 = using(
      (arena) => _consumeJson<String>(
        _buildEscpos!(jsonStr.toNativeUtf8(allocator: arena)),
      ),
    );
    if (b64 == null) return null;
    return base64Decode(b64);
  }

  int? exportZstdBackup(String dbPath, String outPath) {
    if (_exportZstd == null) return null;
    return using(
      (arena) => _consumeJson<num>(
        _exportZstd!(
          dbPath.toNativeUtf8(allocator: arena),
          outPath.toNativeUtf8(allocator: arena),
        ),
      )?.toInt(),
    );
  }

  int? restoreZstdBackup(String backupPath, String targetDbPath) {
    if (_restoreZstd == null) return null;
    return using(
      (arena) => _consumeJson<num>(
        _restoreZstd!(
          backupPath.toNativeUtf8(allocator: arena),
          targetDbPath.toNativeUtf8(allocator: arena),
        ),
      )?.toInt(),
    );
  }
}

/// Offline-first SQLite repository powering KhataOne across Android, iOS, macOS, Windows, and Linux.
class KhataOfflineDb {
  static final KhataOfflineDb instance = KhataOfflineDb._();
  KhataOfflineDb._();

  sqf.Database? _db;
  Future<sqf.Database>? _openingDb;
  final RustCoreNative native = RustCoreNative();
  final _uuid = const Uuid();

  Future<sqf.Database> get db {
    if (_db != null) return Future.value(_db!);
    return _openingDb ??= _openAndInitDb();
  }

  Future<sqf.Database> _openAndInitDb() async {
    try {
      if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
        sqfliteFfiInit();
        sqf.databaseFactory = databaseFactoryFfi;
      }
      final dir = await getApplicationDocumentsDirectory();
      final dbPath = p.join(dir.path, 'khataone.db');
      final database = await sqf.openDatabase(
        dbPath,
        version: 1,
        onConfigure: (database) async {
          await database.execute('PRAGMA foreign_keys = ON');
        },
        onCreate: (database, version) async {
          await database.execute('''
          CREATE TABLE kv_settings (
            key TEXT PRIMARY KEY NOT NULL,
            value TEXT NOT NULL
          )
        ''');
          await database.execute('''
          CREATE TABLE businesses (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            email TEXT NOT NULL DEFAULT '',
            address TEXT NOT NULL DEFAULT '',
            state_code TEXT NOT NULL DEFAULT '27',
            gstin TEXT NOT NULL DEFAULT '',
            tax_mode TEXT NOT NULL DEFAULT 'india_gst',
            currency_code TEXT NOT NULL DEFAULT 'INR',
            currency_symbol TEXT NOT NULL DEFAULT '₹',
            upi_id TEXT NOT NULL DEFAULT '',
            setup_completed INTEGER NOT NULL DEFAULT 0
          )
        ''');
          await database.execute('''
          CREATE TABLE products (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'General',
            name TEXT NOT NULL,
            sku TEXT NOT NULL DEFAULT '',
            barcode TEXT NOT NULL DEFAULT '',
            hsn_code TEXT NOT NULL DEFAULT '',
            unit TEXT NOT NULL DEFAULT 'pcs',
            pack_unit TEXT NOT NULL DEFAULT '',
            pack_size REAL NOT NULL DEFAULT 1.0,
            cost_price REAL NOT NULL DEFAULT 0.0,
            sell_price REAL NOT NULL,
            mrp REAL NOT NULL DEFAULT 0.0,
            tax_rate REAL NOT NULL DEFAULT 0.0,
            tax_inclusive INTEGER NOT NULL DEFAULT 1,
            cess_rate REAL NOT NULL DEFAULT 0.0,
            stock_qty REAL NOT NULL DEFAULT 0.0,
            low_stock_alert REAL NOT NULL DEFAULT 5.0,
            track_expiry INTEGER NOT NULL DEFAULT 0,
            expiry_date TEXT NOT NULL DEFAULT '',
            tiers_json TEXT NOT NULL DEFAULT '[]'
          )
        ''');
          await database.execute('''
          CREATE TABLE parties (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            kind TEXT NOT NULL,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            gstin TEXT NOT NULL DEFAULT '',
            address TEXT NOT NULL DEFAULT '',
            credit_limit REAL NOT NULL DEFAULT 0.0,
            balance REAL NOT NULL DEFAULT 0.0,
            loyalty_points INTEGER NOT NULL DEFAULT 0
          )
        ''');
          await database.execute('''
          CREATE TABLE invoices (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            doc_type TEXT NOT NULL,
            bill_no TEXT NOT NULL,
            party_id TEXT,
            party_name TEXT NOT NULL,
            subtotal REAL NOT NULL,
            discount_total REAL NOT NULL,
            tax_total REAL NOT NULL,
            round_off REAL NOT NULL,
            grand_total REAL NOT NULL,
            paid_amount REAL NOT NULL,
            due_amount REAL NOT NULL,
            status TEXT NOT NULL,
            payment_modes TEXT NOT NULL,
            items_json TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
          await database.execute('''
          CREATE TABLE expenses (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            category TEXT NOT NULL,
            amount REAL NOT NULL,
            mode TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
          )
        ''');
          await database.execute('''
          CREATE TABLE day_closings (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            closing_date TEXT NOT NULL,
            opening_cash REAL NOT NULL,
            expected_cash REAL NOT NULL,
            counted_cash REAL NOT NULL,
            difference REAL NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
          await database.execute('''
          CREATE TABLE purchase_orders (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL,
            po_number TEXT NOT NULL,
            supplier_id TEXT,
            supplier_name TEXT NOT NULL,
            status TEXT NOT NULL,
            total_amount REAL NOT NULL,
            paid_amount REAL NOT NULL,
            items_json TEXT NOT NULL,
            created_at INTEGER NOT NULL
          )
        ''');
        },
      );
      await database.execute('''
        CREATE TABLE IF NOT EXISTS purchase_orders (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          po_number TEXT NOT NULL,
          supplier_id TEXT,
          supplier_name TEXT NOT NULL,
          status TEXT NOT NULL,
          total_amount REAL NOT NULL,
          paid_amount REAL NOT NULL,
          items_json TEXT NOT NULL,
          created_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS offers (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          title TEXT NOT NULL,
          kind TEXT NOT NULL,
          discount_pct REAL NOT NULL DEFAULT 0.0,
          min_bill_amount REAL NOT NULL DEFAULT 0.0,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS staff_pins (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          name TEXT NOT NULL,
          role TEXT NOT NULL,
          pin_hash TEXT NOT NULL,
          is_active INTEGER NOT NULL DEFAULT 1
        )
      ''');
      await _ensureDefaultWorkspace(database);
      _db = database;
      return database;
    } catch (_) {
      _openingDb = null;
      rethrow;
    }
  }

  /// Zero-login instant workspace bootstrap on first launch.
  Future<void> _ensureDefaultWorkspace(sqf.Database database) async {
    await database.transaction((txn) async {
      final rows = await txn.query('businesses', limit: 1);
      final String bizId;
      if (rows.isEmpty) {
        bizId = _uuid.v4();
        await txn.insert('businesses', {
          'id': bizId,
          'name': 'My Shop',
          'phone': '',
          'email': '',
          'address': '',
          'state_code': '27',
          'gstin': '',
          'tax_mode': 'india_gst',
          'currency_code': 'INR',
          'currency_symbol': '₹',
          'upi_id': '',
          'setup_completed': 0,
        }, conflictAlgorithm: sqf.ConflictAlgorithm.ignore);
      } else {
        bizId = rows.first['id'] as String;
      }
      await txn.insert('kv_settings', {
        'key': 'active_business_id',
        'value': bizId,
      }, conflictAlgorithm: sqf.ConflictAlgorithm.ignore);
    });
  }

  Future<BusinessProfile> getActiveBusiness() async {
    final database = await db;
    final kv = await database.query(
      'kv_settings',
      where: 'key = ?',
      whereArgs: ['active_business_id'],
    );
    var rows = kv.isNotEmpty
        ? await database.query(
            'businesses',
            where: 'id = ?',
            whereArgs: [kv.first['value']],
          )
        : await database.query('businesses', limit: 1);
    if (rows.isEmpty) {
      await _ensureDefaultWorkspace(database);
      rows = await database.query('businesses', limit: 1);
    }
    final r = rows.first;
    return BusinessProfile(
      id: r['id'] as String,
      name: r['name'] as String,
      phone: r['phone'] as String,
      email: r['email'] as String,
      address: r['address'] as String,
      stateCode: r['state_code'] as String,
      gstin: r['gstin'] as String,
      taxMode: taxModeFromString(r['tax_mode'] as String),
      currencyCode: r['currency_code'] as String,
      currencySymbol: r['currency_symbol'] as String,
      upiId: r['upi_id'] as String,
      setupCompleted: (r['setup_completed'] as int) == 1,
    );
  }

  Future<void> updateBusiness(BusinessProfile b) async {
    final database = await db;
    await database.update(
      'businesses',
      {
        'name': b.name,
        'phone': b.phone,
        'email': b.email,
        'address': b.address,
        'state_code': b.stateCode,
        'gstin': b.gstin,
        'tax_mode': taxModeToString(b.taxMode),
        'currency_code': b.currencyCode,
        'currency_symbol': b.currencySymbol,
        'upi_id': b.upiId,
        'setup_completed': b.setupCompleted ? 1 : 0,
      },
      where: 'id = ?',
      whereArgs: [b.id],
    );
  }

  Future<List<ProductItem>> loadProducts(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'products',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows.map((r) {
      final rawTiers = jsonDecode(r['tiers_json'] as String) as List<dynamic>;
      return ProductItem(
        id: r['id'] as String,
        businessId: r['business_id'] as String,
        category: r['category'] as String,
        name: r['name'] as String,
        sku: r['sku'] as String,
        barcode: r['barcode'] as String,
        hsnCode: r['hsn_code'] as String,
        unit: r['unit'] as String,
        packUnit: r['pack_unit'] as String,
        packSize: (r['pack_size'] as num).toDouble(),
        costPrice: (r['cost_price'] as num).toDouble(),
        sellPrice: (r['sell_price'] as num).toDouble(),
        mrp: (r['mrp'] as num).toDouble(),
        taxRate: (r['tax_rate'] as num).toDouble(),
        taxInclusive: (r['tax_inclusive'] as int) == 1,
        cessRate: (r['cess_rate'] as num).toDouble(),
        stockQty: (r['stock_qty'] as num).toDouble(),
        lowStockAlert: (r['low_stock_alert'] as num).toDouble(),
        trackExpiry: (r['track_expiry'] as int) == 1,
        expiryDate: r['expiry_date'] as String,
        priceTiers: rawTiers
            .map((e) => PriceTier.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
    }).toList();
  }

  Map<String, Object?> _productToRow(ProductItem item) {
    final id = item.id.isEmpty ? _uuid.v4() : item.id;
    return {
      'id': id,
      'business_id': item.businessId,
      'category': item.category,
      'name': item.name,
      'sku': item.sku,
      'barcode': item.barcode,
      'hsn_code': item.hsnCode,
      'unit': item.unit,
      'pack_unit': item.packUnit,
      'pack_size': item.packSize,
      'cost_price': item.costPrice,
      'sell_price': item.sellPrice,
      'mrp': item.mrp,
      'tax_rate': item.taxRate,
      'tax_inclusive': item.taxInclusive ? 1 : 0,
      'cess_rate': item.cessRate,
      'stock_qty': item.stockQty,
      'low_stock_alert': item.lowStockAlert,
      'track_expiry': item.trackExpiry ? 1 : 0,
      'expiry_date': item.expiryDate,
      'tiers_json': item.tiersJson(),
    };
  }

  Future<void> saveProduct(ProductItem item) async {
    final database = await db;
    await database.insert(
      'products',
      _productToRow(item),
      conflictAlgorithm: sqf.ConflictAlgorithm.replace,
    );
  }

  Future<void> saveProductsBatch(List<ProductItem> items) async {
    if (items.isEmpty) return;
    final database = await db;
    await database.transaction((txn) async {
      final batch = txn.batch();
      for (final item in items) {
        batch.insert(
          'products',
          _productToRow(item),
          conflictAlgorithm: sqf.ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<void> deleteProduct(String id) async {
    final database = await db;
    await database.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<PartyAccount>> loadParties(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'parties',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows
        .map(
          (r) => PartyAccount(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            kind: r['kind'] as String,
            name: r['name'] as String,
            phone: r['phone'] as String,
            gstin: r['gstin'] as String,
            address: r['address'] as String,
            creditLimit: (r['credit_limit'] as num).toDouble(),
            balance: (r['balance'] as num).toDouble(),
            loyaltyPoints: r['loyalty_points'] as int,
          ),
        )
        .toList();
  }

  Future<void> saveParty(PartyAccount party) async {
    final database = await db;
    final id = party.id.isEmpty ? _uuid.v4() : party.id;
    await database.insert('parties', {
      'id': id,
      'business_id': party.businessId,
      'kind': party.kind,
      'name': party.name,
      'phone': party.phone,
      'gstin': party.gstin,
      'address': party.address,
      'credit_limit': party.creditLimit,
      'balance': party.balance,
      'loyalty_points': party.loyaltyPoints,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
  }

  Future<void> recordPartySettlement(String partyId, double deltaAmount) async {
    final database = await db;
    await database.rawUpdate(
      'UPDATE parties SET balance = MAX(0, balance - ?) WHERE id = ?',
      [deltaAmount, partyId],
    );
  }

  Future<List<InvoiceRecord>> loadInvoices(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'invoices',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
    );
    return rows.map((r) {
      final rawItems = jsonDecode(r['items_json'] as String) as List<dynamic>;
      final items = rawItems
          .map(
            (e) => InvoiceLineRecord(
              name: e['name'] as String,
              hsnCode: (e['hsnCode'] ?? '') as String,
              unit: e['unit'] as String,
              qty: (e['qty'] as num).toDouble(),
              unitPrice: (e['unitPrice'] as num).toDouble(),
              discountAmount: (e['discountAmount'] as num).toDouble(),
              taxRate: (e['taxRate'] as num).toDouble(),
              cgst: (e['cgst'] as num).toDouble(),
              sgst: (e['sgst'] as num).toDouble(),
              igst: (e['igst'] as num).toDouble(),
              lineTotal: (e['lineTotal'] as num).toDouble(),
            ),
          )
          .toList();
      return InvoiceRecord(
        id: r['id'] as String,
        businessId: r['business_id'] as String,
        docType: r['doc_type'] as String,
        billNo: r['bill_no'] as String,
        partyId: r['party_id'] as String?,
        partyName: r['party_name'] as String,
        subtotal: (r['subtotal'] as num).toDouble(),
        discountTotal: (r['discount_total'] as num).toDouble(),
        taxTotal: (r['tax_total'] as num).toDouble(),
        roundOff: (r['round_off'] as num).toDouble(),
        grandTotal: (r['grand_total'] as num).toDouble(),
        paidAmount: (r['paid_amount'] as num).toDouble(),
        dueAmount: (r['due_amount'] as num).toDouble(),
        status: r['status'] as String,
        paymentModes: r['payment_modes'] as String,
        createdAt: r['created_at'] as int,
        items: items,
      );
    }).toList();
  }

  Future<InvoiceRecord> saveInvoice({
    required BusinessProfile biz,
    required String docType,
    required List<CartLine> lines,
    required CartTotals totals,
    required String? partyId,
    required String partyName,
    required double paidAmount,
    required String paymentModes,
  }) async {
    final database = await db;
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = ?',
      [biz.id, docType],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final prefix = switch (docType) {
      'estimate' => 'EST',
      'challan' => 'DC',
      'return' => 'RET',
      _ => 'INV',
    };
    final billNo = '$prefix-${seq.toString().padLeft(4, '0')}';
    final dueAmount = max(
      0.0,
      ((totals.grandTotal - paidAmount) * 100).round() / 100,
    );
    final status = dueAmount <= 0.01
        ? 'paid'
        : (paidAmount > 0 ? 'partial' : 'unpaid');

    final itemsList = List.generate(lines.length, (i) {
      final l = lines[i];
      final t = totals.lineTaxes[i];
      return {
        'productId': l.product.id,
        'name': l.product.name,
        'hsnCode': l.product.hsnCode,
        'unit': l.sellByPack && l.product.packUnit.isNotEmpty
            ? l.product.packUnit
            : l.product.unit,
        'qty': l.qty,
        'unitPrice': l.unitPrice,
        'discountAmount': l.discountAmount,
        'taxRate': l.product.taxRate,
        'cgst': t.cgst,
        'sgst': t.sgst,
        'igst': t.igst,
        'lineTotal': t.lineTotal,
      };
    });

    await database.transaction((txn) async {
      await txn.insert('invoices', {
        'id': id,
        'business_id': biz.id,
        'doc_type': docType,
        'bill_no': billNo,
        'party_id': partyId,
        'party_name': partyName,
        'subtotal': totals.subtotal,
        'discount_total': totals.discountTotal,
        'tax_total': totals.taxTotal,
        'round_off': totals.roundOff,
        'grand_total': totals.grandTotal,
        'paid_amount': paidAmount,
        'due_amount': dueAmount,
        'status': status,
        'payment_modes': paymentModes,
        'items_json': jsonEncode(itemsList),
        'created_at': now,
      });

      if (docType == 'invoice' || docType == 'challan') {
        for (final l in lines) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
            [l.effectiveQty, l.product.id],
          );
        }
      } else if (docType == 'return') {
        for (final l in lines) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
            [l.effectiveQty, l.product.id],
          );
        }
      }

      if (docType == 'invoice' && partyId != null) {
        if (dueAmount > 0) {
          await txn.rawUpdate(
            'UPDATE parties SET balance = balance + ? WHERE id = ?',
            [dueAmount, partyId],
          );
        }
        final earnedPts = (totals.grandTotal / 100).floor();
        if (earnedPts > 0) {
          await txn.rawUpdate(
            'UPDATE parties SET loyalty_points = loyalty_points + ? WHERE id = ?',
            [earnedPts, partyId],
          );
        }
      }
    });

    return InvoiceRecord(
      id: id,
      businessId: biz.id,
      docType: docType,
      billNo: billNo,
      partyId: partyId,
      partyName: partyName,
      subtotal: totals.subtotal,
      discountTotal: totals.discountTotal,
      taxTotal: totals.taxTotal,
      roundOff: totals.roundOff,
      grandTotal: totals.grandTotal,
      paidAmount: paidAmount,
      dueAmount: dueAmount,
      status: status,
      paymentModes: paymentModes,
      createdAt: now,
      items: itemsList
          .map(
            (e) => InvoiceLineRecord(
              name: e['name'] as String,
              hsnCode: e['hsnCode'] as String,
              unit: e['unit'] as String,
              qty: (e['qty'] as num).toDouble(),
              unitPrice: (e['unitPrice'] as num).toDouble(),
              discountAmount: (e['discountAmount'] as num).toDouble(),
              taxRate: (e['taxRate'] as num).toDouble(),
              cgst: (e['cgst'] as num).toDouble(),
              sgst: (e['sgst'] as num).toDouble(),
              igst: (e['igst'] as num).toDouble(),
              lineTotal: (e['lineTotal'] as num).toDouble(),
            ),
          )
          .toList(),
    );
  }

  Future<List<ExpenseRecord>> loadExpenses(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'expenses',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (r) => ExpenseRecord(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            category: r['category'] as String,
            amount: (r['amount'] as num).toDouble(),
            mode: r['mode'] as String,
            note: r['note'] as String,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> addExpense(
    String businessId,
    String category,
    double amount,
    String mode,
    String note,
  ) async {
    final database = await db;
    await database.insert('expenses', {
      'id': _uuid.v4(),
      'business_id': businessId,
      'category': category,
      'amount': amount,
      'mode': mode,
      'note': note,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<String?> getKv(String key) async {
    final database = await db;
    final rows = await database.query(
      'kv_settings',
      where: 'key = ?',
      whereArgs: [key],
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String;
  }

  Future<void> setKv(String key, String value) async {
    final database = await db;
    await database.insert('kv_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
  }

  Future<String> exportJsonBackup() async {
    final database = await db;
    final biz = await database.query('businesses');
    final prods = await database.query('products');
    final parties = await database.query('parties');
    final invoices = await database.query('invoices');
    final expenses = await database.query('expenses');
    final pos = await database.query('purchase_orders');
    final payload = jsonEncode({
      'app': 'KhataOne',
      'version': 2,
      'exportedAt': DateTime.now().toIso8601String(),
      'businesses': biz,
      'products': prods,
      'parties': parties,
      'invoices': invoices,
      'expenses': expenses,
      'purchase_orders': pos,
    });
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      ),
    );
    await outFile.writeAsString(payload);
    return outFile.path;
  }

  // --- Phase 2: Multi-Business, Document Conversion, Purchase Orders, Stocktake & CSV ---

  Future<List<BusinessProfile>> listBusinesses() async {
    final database = await db;
    final rows = await database.query(
      'businesses',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows
        .map(
          (r) => BusinessProfile(
            id: r['id'] as String,
            name: r['name'] as String,
            phone: r['phone'] as String,
            email: r['email'] as String,
            address: r['address'] as String,
            stateCode: r['state_code'] as String,
            gstin: r['gstin'] as String,
            taxMode: taxModeFromString(r['tax_mode'] as String),
            currencyCode: r['currency_code'] as String,
            currencySymbol: r['currency_symbol'] as String,
            upiId: r['upi_id'] as String,
            setupCompleted: (r['setup_completed'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<BusinessProfile> createBusiness({
    required String name,
    TaxMode taxMode = TaxMode.indiaGst,
    String currencyCode = 'INR',
    String currencySymbol = '₹',
  }) async {
    final database = await db;
    final id = _uuid.v4();
    await database.insert('businesses', {
      'id': id,
      'name': name,
      'phone': '',
      'email': '',
      'address': '',
      'state_code': '27',
      'gstin': '',
      'tax_mode': taxModeToString(taxMode),
      'currency_code': currencyCode,
      'currency_symbol': currencySymbol,
      'upi_id': '',
      'setup_completed': 1,
    });
    await setKv('active_business_id', id);
    return getActiveBusiness();
  }

  Future<void> switchBusiness(String businessId) async {
    await setKv('active_business_id', businessId);
  }

  /// Converts an Estimate or Delivery Challan into a paid/unpaid Invoice.
  Future<void> convertDocToInvoice(String docId, {bool markPaid = true}) async {
    final database = await db;
    final rows = await database.query(
      'invoices',
      where: 'id = ?',
      whereArgs: [docId],
    );
    if (rows.isEmpty) return;
    final src = rows.first;
    final prevType = src['doc_type'] as String;
    if (prevType == 'invoice') return;

    final bizId = src['business_id'] as String;
    final countRes = await database.rawQuery(
      "SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = 'invoice'",
      [bizId],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final newBillNo = 'INV-${seq.toString().padLeft(4, '0')}';
    final grandTotal = (src['grand_total'] as num).toDouble();
    final rawItems = jsonDecode(src['items_json'] as String) as List<dynamic>;

    await database.transaction((txn) async {
      await txn.insert('invoices', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'doc_type': 'invoice',
        'bill_no': newBillNo,
        'party_id': src['party_id'],
        'party_name': src['party_name'],
        'subtotal': src['subtotal'],
        'discount_total': src['discount_total'],
        'tax_total': src['tax_total'],
        'round_off': src['round_off'],
        'grand_total': grandTotal,
        'paid_amount': markPaid ? grandTotal : 0.0,
        'due_amount': markPaid ? 0.0 : grandTotal,
        'status': markPaid ? 'paid' : 'unpaid',
        'payment_modes': markPaid ? 'cash' : 'due',
        'items_json': src['items_json'],
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      // Estimates did not deduct stock earlier; deduct now upon conversion
      if (prevType == 'estimate') {
        for (final item in rawItems) {
          final pid = item['productId'] as String?;
          final qty = (item['qty'] as num).toDouble();
          if (pid != null) {
            await txn.rawUpdate(
              'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
              [qty, pid],
            );
          }
        }
      }
      if (!markPaid && src['party_id'] != null) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = balance + ? WHERE id = ?',
          [grandTotal, src['party_id']],
        );
      }
    });
  }

  Future<List<PurchaseOrderRecord>> loadPurchaseOrders(
    String businessId,
  ) async {
    final database = await db;
    final rows = await database.query(
      'purchase_orders',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
    );
    return rows.map((r) {
      final rawItems = jsonDecode(r['items_json'] as String) as List<dynamic>;
      return PurchaseOrderRecord(
        id: r['id'] as String,
        businessId: r['business_id'] as String,
        poNumber: r['po_number'] as String,
        supplierId: r['supplier_id'] as String?,
        supplierName: r['supplier_name'] as String,
        status: r['status'] as String,
        totalAmount: (r['total_amount'] as num).toDouble(),
        paidAmount: (r['paid_amount'] as num).toDouble(),
        items: rawItems
            .map((e) => PurchaseOrderItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        createdAt: r['created_at'] as int,
      );
    }).toList();
  }

  Future<void> createPurchaseOrder({
    required String businessId,
    String? supplierId,
    required String supplierName,
    required List<PurchaseOrderItem> items,
    bool receiveImmediately = false,
    double paidAmount = 0,
  }) async {
    final database = await db;
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM purchase_orders WHERE business_id = ?',
      [businessId],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final poNumber = 'PO-${seq.toString().padLeft(4, '0')}';
    final total = items.fold(0.0, (sum, i) => sum + i.lineTotal);
    final id = _uuid.v4();

    await database.transaction((txn) async {
      await txn.insert('purchase_orders', {
        'id': id,
        'business_id': businessId,
        'po_number': poNumber,
        'supplier_id': supplierId,
        'supplier_name': supplierName,
        'status': receiveImmediately ? 'received' : 'ordered',
        'total_amount': total,
        'paid_amount': receiveImmediately ? paidAmount : 0.0,
        'items_json': jsonEncode(items.map((e) => e.toJson()).toList()),
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });

      if (receiveImmediately) {
        for (final item in items) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty + ?, cost_price = ? WHERE id = ?',
            [item.qty, item.costPrice, item.productId],
          );
        }
        final due = max(0.0, total - paidAmount);
        if (due > 0 && supplierId != null) {
          await txn.rawUpdate(
            'UPDATE parties SET balance = balance + ? WHERE id = ?',
            [due, supplierId],
          );
        }
      }
    });
  }

  Future<void> receivePurchaseOrder(
    String poId, {
    required double paidAmount,
  }) async {
    final database = await db;
    final rows = await database.query(
      'purchase_orders',
      where: 'id = ?',
      whereArgs: [poId],
    );
    if (rows.isEmpty) return;
    final po = rows.first;
    if (po['status'] == 'received') return;

    final total = (po['total_amount'] as num).toDouble();
    final supplierId = po['supplier_id'] as String?;
    final rawItems = jsonDecode(po['items_json'] as String) as List<dynamic>;

    await database.transaction((txn) async {
      await txn.update(
        'purchase_orders',
        {'status': 'received', 'paid_amount': paidAmount},
        where: 'id = ?',
        whereArgs: [poId],
      );
      for (final raw in rawItems) {
        final item = PurchaseOrderItem.fromJson(raw as Map<String, dynamic>);
        await txn.rawUpdate(
          'UPDATE products SET stock_qty = stock_qty + ?, cost_price = ? WHERE id = ?',
          [item.qty, item.costPrice, item.productId],
        );
      }
      final due = max(0.0, total - paidAmount);
      if (due > 0 && supplierId != null) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = balance + ? WHERE id = ?',
          [due, supplierId],
        );
      }
    });
  }

  Future<void> applyStocktake(Map<String, double> countedByProductId) async {
    final database = await db;
    await database.transaction((txn) async {
      for (final entry in countedByProductId.entries) {
        await txn.update(
          'products',
          {'stock_qty': entry.value},
          where: 'id = ?',
          whereArgs: [entry.key],
        );
      }
    });
  }

  /// Imports CSV lines (`name,category,sku,barcode,hsn,unit,cost_price,sell_price,tax_rate,stock_qty`).
  Future<int> importProductsCsv(String businessId, String csvText) async {
    final lines = const LineSplitter()
        .convert(csvText)
        .where((l) => l.trim().isNotEmpty)
        .toList();
    if (lines.isEmpty) return 0;

    int imported = 0;
    final database = await db;
    await database.transaction((txn) async {
      for (int i = 0; i < lines.length; i++) {
        final cols = lines[i].split(',').map((c) => c.trim()).toList();
        if (cols.isEmpty || cols.first.isEmpty) continue;
        if (i == 0 && cols.first.toLowerCase() == 'name')
          continue; // skip header row

        String col(int idx, [String def = '']) =>
            idx < cols.length ? cols[idx] : def;
        final sell = double.tryParse(col(7, '0')) ?? 0;
        await txn.insert('products', {
          'id': _uuid.v4(),
          'business_id': businessId,
          'category': col(1, 'General').isEmpty ? 'General' : col(1, 'General'),
          'name': col(0),
          'sku': col(2),
          'barcode': col(3),
          'hsn_code': col(4),
          'unit': col(5, 'pcs').isEmpty ? 'pcs' : col(5, 'pcs'),
          'pack_unit': '',
          'pack_size': 1.0,
          'cost_price': double.tryParse(col(6, '0')) ?? 0,
          'sell_price': sell,
          'mrp': sell,
          'tax_rate': double.tryParse(col(8, '0')) ?? 0,
          'tax_inclusive': 1,
          'cess_rate': 0.0,
          'stock_qty': double.tryParse(col(9, '0')) ?? 0,
          'low_stock_alert': 5.0,
          'track_expiry': 0,
          'expiry_date': '',
          'tiers_json': '[]',
        });
        imported++;
      }
    });
    return imported;
  }

  Future<String> exportProductsCsv(String businessId) async {
    final products = await loadProducts(businessId);
    final buf = StringBuffer(
      'name,category,sku,barcode,hsn,unit,cost_price,sell_price,tax_rate,stock_qty\n',
    );
    for (final p in products) {
      final safeName = p.name.replaceAll(',', ' ');
      buf.writeln(
        '$safeName,${p.category},${p.sku},${p.barcode},${p.hsnCode},${p.unit},${p.costPrice},${p.sellPrice},${p.taxRate},${p.stockQty}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_products_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  // --- Phase 3: Offers, Loyalty, Optional Local PIN Lock, Backup Restore & Tax Exports ---

  Future<List<OfferRule>> loadOffers(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'offers',
      where: 'business_id = ?',
      whereArgs: [businessId],
    );
    return rows
        .map(
          (r) => OfferRule(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            title: r['title'] as String,
            kind: r['kind'] as String,
            discountPct: (r['discount_pct'] as num).toDouble(),
            minBillAmount: (r['min_bill_amount'] as num).toDouble(),
            isActive: (r['is_active'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> saveOffer(OfferRule offer) async {
    final database = await db;
    final id = offer.id.isEmpty ? _uuid.v4() : offer.id;
    await database.insert('offers', {
      'id': id,
      'business_id': offer.businessId,
      'title': offer.title,
      'kind': offer.kind,
      'discount_pct': offer.discountPct,
      'min_bill_amount': offer.minBillAmount,
      'is_active': offer.isActive ? 1 : 0,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
  }

  Future<void> toggleOffer(String offerId, bool isActive) async {
    final database = await db;
    await database.update(
      'offers',
      {'is_active': isActive ? 1 : 0},
      where: 'id = ?',
      whereArgs: [offerId],
    );
  }

  Future<void> deleteOffer(String offerId) async {
    final database = await db;
    await database.delete('offers', where: 'id = ?', whereArgs: [offerId]);
  }

  String _hashPin(String pin) => native.hashPin(pin);

  Future<List<StaffPinEntry>> loadStaffPins(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'staff_pins',
      where: 'business_id = ?',
      whereArgs: [businessId],
    );
    return rows
        .map(
          (r) => StaffPinEntry(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            name: r['name'] as String,
            role: r['role'] as String,
            pinHash: r['pin_hash'] as String,
            isActive: (r['is_active'] as int) == 1,
          ),
        )
        .toList();
  }

  Future<void> addStaffPin({
    required String businessId,
    required String name,
    required String role,
    required String rawPin,
  }) async {
    final database = await db;
    await database.insert('staff_pins', {
      'id': _uuid.v4(),
      'business_id': businessId,
      'name': name,
      'role': role,
      'pin_hash': _hashPin(rawPin.trim()),
      'is_active': 1,
    });
  }

  Future<void> deleteStaffPin(String id) async {
    final database = await db;
    await database.delete('staff_pins', where: 'id = ?', whereArgs: [id]);
  }

  Future<StaffPinEntry?> verifyStaffPin(
    String businessId,
    String rawPin,
  ) async {
    final h = _hashPin(rawPin.trim());
    final pins = await loadStaffPins(businessId);
    for (final p in pins) {
      if (p.isActive && p.pinHash == h) return p;
    }
    return null;
  }

  Future<int> restoreJsonBackup(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    if (decoded['app'] != 'KhataOne') {
      throw const FormatException('Not a valid KhataOne backup file');
    }
    final database = await db;
    int restoredRows = 0;
    await database.transaction((txn) async {
      for (final table in [
        'businesses',
        'products',
        'parties',
        'invoices',
        'expenses',
        'purchase_orders',
      ]) {
        final rows = decoded[table] as List<dynamic>?;
        if (rows == null) continue;
        await txn.delete(table);
        for (final row in rows) {
          await txn.insert(table, Map<String, Object?>.from(row as Map));
          restoredRows++;
        }
      }
      final bizList = decoded['businesses'] as List<dynamic>?;
      if (bizList != null && bizList.isNotEmpty) {
        final firstId = (bizList.first as Map)['id'] as String;
        await txn.insert('kv_settings', {
          'key': 'active_business_id',
          'value': firstId,
        }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
      }
    });
    return restoredRows;
  }

  Future<String> exportGstReportCsv(String businessId) async {
    final invoices = (await loadInvoices(businessId))
        .where((i) => i.docType == 'invoice')
        .toList();
    final buf = StringBuffer(
      'bill_no,date,party,subtotal,cgst,sgst,igst,tax_total,grand_total,status\n',
    );
    for (final inv in invoices) {
      final cgst = inv.items.fold(0.0, (a, b) => a + b.cgst);
      final sgst = inv.items.fold(0.0, (a, b) => a + b.sgst);
      final igst = inv.items.fold(0.0, (a, b) => a + b.igst);
      final dt = DateTime.fromMillisecondsSinceEpoch(inv.createdAt)
          .toIso8601String();
      final party = inv.partyName.replaceAll(',', ' ');
      buf.writeln(
        '${inv.billNo},$dt,$party,${inv.subtotal},$cgst,$sgst,$igst,${inv.taxTotal},${inv.grandTotal},${inv.status}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_gst_report_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  /// Generates Saudi ZATCA Phase 1 Base64 TLV QR payload (Tags 1..5) via Rust FFI when available.
  String generateZatcaQrPayload({
    required String sellerName,
    required String vatNumber,
    required String isoTimestamp,
    required double total,
    required double vatTotal,
  }) {
    return native.buildZatcaQr(
      sellerName,
      vatNumber,
      isoTimestamp,
      total,
      vatTotal,
    );
  }

  /// Generates ESC/POS thermal receipt bytes via Rust FFI (or Dart fallback).
  List<int> buildEscposReceiptBytes({
    required BusinessProfile biz,
    required InvoiceRecord inv,
    int cols = 48,
    bool kickDrawer = false,
  }) {
    final rustBytes = native.buildEscposBytesNative({
      'business': {
        'id': biz.id,
        'name': biz.name,
        'phone': biz.phone,
        'email': biz.email,
        'address': biz.address,
        'state_code': biz.stateCode,
        'gstin': biz.gstin,
        'tax_mode': taxModeToString(biz.taxMode),
        'currency_code': biz.currencyCode,
        'currency_symbol': biz.currencySymbol,
        'upi_id': biz.upiId,
        'logo_path': '',
        'settings_json': '{}',
        'created_at': 0,
        'updated_at': 0,
      },
      'bill_no': inv.billNo,
      'party_name': inv.partyName,
      'lines': [
        for (final it in inv.items)
          {
            'product_id': null,
            'name': it.name,
            'hsn_code': it.hsnCode,
            'unit': it.unit,
            'qty': it.qty,
            'unit_price': it.unitPrice,
            'discount_amount': it.discountAmount,
            'tax_rate': it.taxRate,
            'tax_inclusive': true,
            'cess_rate': 0.0,
          },
      ],
      'bill_discount': inv.discountTotal,
      'is_interstate': inv.items.any((e) => e.igst > 0),
      'cols': cols,
      'kick_drawer': kickDrawer,
    });
    if (rustBytes != null) return rustBytes;

    // Pure-Dart ESC/POS fallback
    final width = cols >= 42 ? 48 : 32;
    final sep = '-' * width;
    final buf = <int>[0x1B, 0x40, 0x1B, 0x61, 0x01, 0x1B, 0x45, 0x01];
    buf.addAll(utf8.encode('${biz.name}\n'));
    buf.addAll([0x1B, 0x45, 0x00]);
    if (biz.address.isNotEmpty) buf.addAll(utf8.encode('${biz.address}\n'));
    if (biz.gstin.isNotEmpty) buf.addAll(utf8.encode('GSTIN: ${biz.gstin}\n'));
    buf.addAll([0x1B, 0x61, 0x00]);
    buf.addAll(
      utf8.encode('$sep\nBill: ${inv.billNo}  Party: ${inv.partyName}\n$sep\n'),
    );
    for (final it in inv.items) {
      buf.addAll(utf8.encode('${it.name}\n'));
      final left =
          '  ${it.qty.toStringAsFixed(1)} ${it.unit} x ${it.unitPrice.toStringAsFixed(2)}';
      final right = '${biz.currencySymbol}${it.lineTotal.toStringAsFixed(2)}';
      final pad = max(1, width - left.length - right.length);
      buf.addAll(utf8.encode('$left${' ' * pad}$right\n'));
    }
    buf.addAll(utf8.encode('$sep\n'));
    final totRight =
        '${biz.currencySymbol}${inv.grandTotal.toStringAsFixed(2)}';
    final totPad = max(1, width - 6 - totRight.length);
    buf.addAll([0x1B, 0x45, 0x01]);
    buf.addAll(utf8.encode('TOTAL:${' ' * totPad}$totRight\n'));
    buf.addAll([0x1B, 0x45, 0x00, 0x1B, 0x61, 0x01]);
    buf.addAll(utf8.encode('\nThank you!\n\n\n'));
    buf.addAll([0x1D, 0x56, 0x41, 0x03]);
    if (kickDrawer) buf.addAll([0x1B, 0x70, 0x00, 0x19, 0xFA]);
    return buf;
  }

  Future<({String ip, int port, int cols, bool kickDrawer})>
  getPrinterConfig() async {
    final ip = await getKv('printer_ip') ?? '';
    final port = int.tryParse(await getKv('printer_port') ?? '9100') ?? 9100;
    final cols = int.tryParse(await getKv('printer_cols') ?? '48') ?? 48;
    final kick = (await getKv('printer_kick') ?? '0') == '1';
    return (ip: ip, port: port, cols: cols, kickDrawer: kick);
  }

  Future<void> savePrinterConfig({
    required String ip,
    required int port,
    required int cols,
    required bool kickDrawer,
  }) async {
    await setKv('printer_ip', ip.trim());
    await setKv('printer_port', '$port');
    await setKv('printer_cols', '$cols');
    await setKv('printer_kick', kickDrawer ? '1' : '0');
  }

  /// Exports compressed `.khataone` Zstd archive via Rust FFI when loaded, else `.json` fallback.
  Future<String> exportBestAvailableBackup() async {
    if (native.isLoaded) {
      final dir = await getApplicationDocumentsDirectory();
      final dbPath = p.join(dir.path, 'khataone.db');
      final outPath = p.join(
        dir.path,
        'khataone_backup_${DateTime.now().millisecondsSinceEpoch}.khataone',
      );
      final written = native.exportZstdBackup(dbPath, outPath);
      if (written != null && written > 0) return outPath;
    }
    return exportJsonBackup();
  }
}
