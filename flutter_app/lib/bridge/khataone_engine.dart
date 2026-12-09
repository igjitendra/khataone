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
      await database.execute('''
        CREATE TABLE IF NOT EXISTS staff_members (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          name TEXT NOT NULL,
          phone TEXT NOT NULL DEFAULT '',
          role TEXT NOT NULL DEFAULT 'cashier',
          salary_type TEXT NOT NULL DEFAULT 'monthly',
          salary_amount REAL NOT NULL DEFAULT 0.0,
          pin_hash TEXT NOT NULL DEFAULT '',
          is_active INTEGER NOT NULL DEFAULT 1,
          joined_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS staff_attendance (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          staff_id TEXT NOT NULL,
          date_key TEXT NOT NULL,
          status TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '',
          updated_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_staff_att_unique
        ON staff_attendance(staff_id, date_key)
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS activity_logs (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          category TEXT NOT NULL,
          title TEXT NOT NULL,
          detail TEXT NOT NULL DEFAULT '',
          actor TEXT NOT NULL DEFAULT 'Owner',
          created_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS recycle_bin (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          entity_type TEXT NOT NULL,
          entity_id TEXT NOT NULL,
          title TEXT NOT NULL,
          subtitle TEXT NOT NULL DEFAULT '',
          payload_json TEXT NOT NULL,
          deleted_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS bank_accounts (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          name TEXT NOT NULL,
          kind TEXT NOT NULL,
          account_no TEXT NOT NULL DEFAULT '',
          ifsc TEXT NOT NULL DEFAULT '',
          opening_balance REAL NOT NULL DEFAULT 0.0,
          current_balance REAL NOT NULL DEFAULT 0.0,
          created_at INTEGER NOT NULL
        )
      ''');
      await database.execute('''
        CREATE TABLE IF NOT EXISTS bank_transactions (
          id TEXT PRIMARY KEY NOT NULL,
          business_id TEXT NOT NULL,
          account_id TEXT NOT NULL,
          tx_type TEXT NOT NULL,
          amount REAL NOT NULL,
          mode TEXT NOT NULL DEFAULT 'bank',
          note TEXT NOT NULL DEFAULT '',
          created_at INTEGER NOT NULL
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

  Future<BusinessProfile> _hydrateBusiness(
    sqf.Database database,
    Map<String, Object?> r,
  ) async {
    final id = r['id'] as String;
    final kvRows = await database.query(
      'kv_settings',
      where: 'key = ?',
      whereArgs: ['biz_extra_$id'],
    );
    final extra = BusinessProfile.parseExtraJson(
      kvRows.isNotEmpty ? kvRows.first['value'] as String : null,
    );
    return BusinessProfile(
      id: id,
      name: r['name'] as String,
      ownerName: extra['ownerName'] ?? '',
      phone: r['phone'] as String,
      email: r['email'] as String,
      address: r['address'] as String,
      stateCode: r['state_code'] as String,
      gstin: r['gstin'] as String,
      taxMode: taxModeFromString(r['tax_mode'] as String),
      currencyCode: r['currency_code'] as String,
      currencySymbol: r['currency_symbol'] as String,
      upiId: r['upi_id'] as String,
      logoPath: extra['logoPath'] ?? '',
      bankHolder: extra['bankHolder'] ?? '',
      bankName: extra['bankName'] ?? '',
      bankAccountNo: extra['bankAccountNo'] ?? '',
      bankIfsc: extra['bankIfsc'] ?? '',
      setupCompleted: (r['setup_completed'] as int) == 1,
    );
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
    return _hydrateBusiness(database, rows.first);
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
    await setKv('biz_extra_${b.id}', b.extraToJson());
    await logActivity(
      businessId: b.id,
      category: 'settings',
      title: 'Updated shop profile (${b.name})',
      detail: b.gstin.isNotEmpty ? 'GSTIN: ${b.gstin}' : b.phone,
    );
  }

  Future<String> saveBusinessLogoFile(
    String businessId,
    String sourceFilePath,
  ) async {
    final dir = await getApplicationDocumentsDirectory();
    final logoDir = Directory(p.join(dir.path, 'khataone_logos'));
    if (!await logoDir.exists()) {
      await logoDir.create(recursive: true);
    }
    final ext = p.extension(sourceFilePath).isEmpty
        ? '.png'
        : p.extension(sourceFilePath);
    final destPath = p.join(
      logoDir.path,
      'logo_${businessId}_${DateTime.now().millisecondsSinceEpoch}$ext',
    );
    await File(sourceFilePath).copy(destPath);
    return destPath;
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
    final isNew = item.id.isEmpty;
    await database.insert(
      'products',
      _productToRow(item),
      conflictAlgorithm: sqf.ConflictAlgorithm.replace,
    );
    await logActivity(
      businessId: item.businessId,
      category: 'inventory',
      title: isNew
          ? 'Added product: ${item.name}'
          : 'Updated product: ${item.name}',
      detail:
          'Price ${item.sellPrice.toStringAsFixed(2)} • Stock ${item.stockQty} ${item.unit}',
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
    await logActivity(
      businessId: items.first.businessId,
      category: 'inventory',
      title: 'Added ${items.length} products in batch',
      detail: items.take(3).map((e) => e.name).join(', '),
    );
  }

  Future<void> deleteProduct(String id) async {
    final database = await db;
    final rows = await database.query(
      'products',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final bizId = row['business_id'] as String;
    final name = row['name'] as String;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'entity_type': 'product',
        'entity_id': id,
        'title': name,
        'subtitle': '${row['category']} • Stock ${row['stock_qty']}',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('products', where: 'id = ?', whereArgs: [id]);
    });
    await logActivity(
      businessId: bizId,
      category: 'inventory',
      title: 'Moved product to Recycle bin: $name',
    );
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

  Future<String> saveParty(PartyAccount party) async {
    final database = await db;
    final isNew = party.id.isEmpty;
    final id = isNew ? _uuid.v4() : party.id;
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
    await logActivity(
      businessId: party.businessId,
      category: 'khata',
      title: isNew
          ? 'Added ${party.kind}: ${party.name}'
          : 'Updated ${party.kind}: ${party.name}',
      detail: party.phone.isNotEmpty ? party.phone : 'Balance ${party.balance}',
    );
    return id;
  }

  Future<void> recordPartySettlement(String partyId, double deltaAmount) async {
    final database = await db;
    final rows = await database.query(
      'parties',
      where: 'id = ?',
      whereArgs: [partyId],
    );
    await database.rawUpdate(
      'UPDATE parties SET balance = MAX(0, balance - ?) WHERE id = ?',
      [deltaAmount, partyId],
    );
    if (rows.isNotEmpty) {
      final pRow = rows.first;
      await logActivity(
        businessId: pRow['business_id'] as String,
        category: 'khata',
        title: 'Settled payment for ${pRow['name']}',
        detail: 'Amount ${deltaAmount.toStringAsFixed(2)}',
      );
    }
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
              productId: (e['productId'] ?? '') as String,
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

  Future<InvoiceExtraMeta> getInvoiceMeta(String invoiceId) async {
    if (invoiceId.isEmpty) return const InvoiceExtraMeta();
    final raw = await getKv('invoice_meta_$invoiceId');
    return InvoiceExtraMeta.fromJsonString(raw);
  }

  Future<String> peekNextBillNo(String businessId, String docType) async {
    final database = await db;
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = ?',
      [businessId, docType],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final prefix = switch (docType) {
      'estimate' => 'EST',
      'proforma' => 'PRF',
      'sale_order' => 'SO',
      'challan' => 'DC',
      'return' => 'RET',
      _ => 'INV',
    };
    return '$prefix-${seq.toString().padLeft(4, '0')}';
  }

  Future<InvoiceRecord> saveInvoice({
    required BusinessProfile biz,
    required String docType,
    required List<CartLine> lines,
    List<AdditionalCharge> extraCharges = const [],
    required CartTotals totals,
    required String? partyId,
    required String partyName,
    required double paidAmount,
    required String paymentModes,
    InvoiceExtraMeta? extraMeta,
  }) async {
    final database = await db;
    final id = _uuid.v4();
    final now =
        extraMeta?.invoiceDateMs ?? DateTime.now().millisecondsSinceEpoch;
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = ?',
      [biz.id, docType],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final prefix = switch (docType) {
      'estimate' => 'EST',
      'proforma' => 'PRF',
      'sale_order' => 'SO',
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

    final itemsList = [
      ...List.generate(lines.length, (i) {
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
      }),
      for (final ch in extraCharges)
        {
          'productId': '',
          'name': ch.label,
          'hsnCode': '',
          'unit': 'chg',
          'qty': 1.0,
          'unitPrice': ch.amount,
          'discountAmount': 0.0,
          'taxRate': 0.0,
          'cgst': 0.0,
          'sgst': 0.0,
          'igst': 0.0,
          'lineTotal': ch.amount,
        },
    ];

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

    if (extraMeta != null && !extraMeta.isEmpty) {
      await setKv('invoice_meta_$id', extraMeta.toJsonString());
    }

    await logActivity(
      businessId: biz.id,
      category: 'sales',
      title: 'Created $docType $billNo ($partyName)',
      detail:
          'Total ${biz.currencySymbol}${totals.grandTotal.toStringAsFixed(2)} • $paymentModes',
    );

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
              productId: (e['productId'] ?? '') as String,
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
    await logActivity(
      businessId: businessId,
      category: 'books',
      title: 'Added expense: $category',
      detail:
          '${amount.toStringAsFixed(2)} ($mode)${note.isNotEmpty ? ' • $note' : ''}',
    );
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

  Future<String> buildJsonBackupPayload() async {
    final database = await db;
    final biz = await database.query('businesses');
    final prods = await database.query('products');
    final parties = await database.query('parties');
    final invoices = await database.query('invoices');
    final expenses = await database.query('expenses');
    final pos = await database.query('purchase_orders');
    final offers = await database.query('offers');
    final staffMembers = await database.query('staff_members');
    final staffAttendance = await database.query('staff_attendance');
    final bankAccounts = await database.query('bank_accounts');
    final bankTxs = await database.query('bank_transactions');
    final dayClosings = await database.query('day_closings');
    final kv = await database.query('kv_settings');
    return jsonEncode({
      'app': 'KhataOne',
      'version': 3,
      'exportedAt': DateTime.now().toIso8601String(),
      'businesses': biz,
      'products': prods,
      'parties': parties,
      'invoices': invoices,
      'expenses': expenses,
      'purchase_orders': pos,
      'offers': offers,
      'staff_members': staffMembers,
      'staff_attendance': staffAttendance,
      'bank_accounts': bankAccounts,
      'bank_transactions': bankTxs,
      'day_closings': dayClosings,
      'kv_settings': kv,
    });
  }

  Future<String> exportJsonBackup({bool saveInBackupFolder = false}) async {
    final payload = await buildJsonBackupPayload();
    final dir = await getApplicationDocumentsDirectory();
    final targetDir = saveInBackupFolder
        ? Directory(p.join(dir.path, 'khataone_backups'))
        : dir;
    if (!await targetDir.exists()) {
      await targetDir.create(recursive: true);
    }
    final outFile = File(
      p.join(
        targetDir.path,
        'khataone_backup_${DateTime.now().millisecondsSinceEpoch}.json',
      ),
    );
    await outFile.writeAsString(payload);
    await setKv('last_backup_at', '${DateTime.now().millisecondsSinceEpoch}');
    return outFile.path;
  }

  // --- Phase 2: Multi-Business, Document Conversion, Purchase Orders, Stocktake & CSV ---

  Future<List<BusinessProfile>> listBusinesses() async {
    final database = await db;
    final rows = await database.query(
      'businesses',
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return [for (final r in rows) await _hydrateBusiness(database, r)];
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
    final rows = await database.query(
      'offers',
      where: 'id = ?',
      whereArgs: [offerId],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': row['business_id'],
        'entity_type': 'offer',
        'entity_id': offerId,
        'title': row['title'],
        'subtitle': '${row['discount_pct']}% OFF',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('offers', where: 'id = ?', whereArgs: [offerId]);
    });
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
    await logActivity(
      businessId: businessId,
      category: 'staff',
      title: 'Added counter PIN for $name ($role)',
    );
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
    final staff = await loadStaffMembers(businessId);
    for (final m in staff) {
      if (m.isActive && m.pinHash.isNotEmpty && m.pinHash == h) {
        return StaffPinEntry(
          id: m.id,
          businessId: m.businessId,
          name: m.name,
          role: m.role,
          pinHash: m.pinHash,
          isActive: m.isActive,
        );
      }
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
        'offers',
        'staff_members',
        'staff_attendance',
        'bank_accounts',
        'bank_transactions',
        'day_closings',
        'kv_settings',
      ]) {
        final rows = decoded[table] as List<dynamic>?;
        if (rows == null) continue;
        await txn.delete(table);
        for (final row in rows) {
          await txn.insert(
            table,
            Map<String, Object?>.from(row as Map),
            conflictAlgorithm: sqf.ConflictAlgorithm.replace,
          );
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
      if (written != null && written > 0) {
        await setKv(
          'last_backup_at',
          '${DateTime.now().millisecondsSinceEpoch}',
        );
        return outPath;
      }
    }
    return exportJsonBackup(saveInBackupFolder: true);
  }

  // --- Phase 4: Activity Log, Recycle Bin, Staff & Attendance, Cash & Bank, Day Closings & Sync ---

  Future<void> logActivity({
    required String businessId,
    required String category,
    required String title,
    String detail = '',
    String actor = 'Owner',
  }) async {
    try {
      final database = await db;
      await database.insert('activity_logs', {
        'id': _uuid.v4(),
        'business_id': businessId,
        'category': category,
        'title': title,
        'detail': detail,
        'actor': actor,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
    } catch (_) {
      // Never block primary transaction if audit log fails.
    }
  }

  Future<List<ActivityLogEntry>> loadActivityLogs(
    String businessId, {
    int limit = 250,
  }) async {
    final database = await db;
    final rows = await database.query(
      'activity_logs',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
      limit: limit,
    );
    return rows
        .map(
          (r) => ActivityLogEntry(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            category: r['category'] as String,
            title: r['title'] as String,
            detail: r['detail'] as String,
            actor: r['actor'] as String,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> clearActivityLogs(String businessId) async {
    final database = await db;
    await database.delete(
      'activity_logs',
      where: 'business_id = ?',
      whereArgs: [businessId],
    );
  }

  Future<String> exportActivityLogsCsv(String businessId) async {
    final logs = await loadActivityLogs(businessId, limit: 1000);
    final buf = StringBuffer('timestamp,category,actor,title,detail\n');
    for (final l in logs) {
      final dt = DateTime.fromMillisecondsSinceEpoch(l.createdAt)
          .toIso8601String();
      buf.writeln(
        '$dt,${l.category},${l.actor.replaceAll(',', ' ')},${l.title.replaceAll(',', ' ')},${l.detail.replaceAll(',', ' ')}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_activity_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  Future<List<RecycleBinEntry>> loadRecycleBin(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'recycle_bin',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'deleted_at DESC',
    );
    return rows
        .map(
          (r) => RecycleBinEntry(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            entityType: r['entity_type'] as String,
            entityId: r['entity_id'] as String,
            title: r['title'] as String,
            subtitle: r['subtitle'] as String,
            payloadJson: r['payload_json'] as String,
            deletedAt: r['deleted_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> deleteParty(String id) async {
    final database = await db;
    final rows = await database.query(
      'parties',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final bizId = row['business_id'] as String;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'entity_type': 'party',
        'entity_id': id,
        'title': row['name'],
        'subtitle': '${row['kind']} • Balance ${row['balance']}',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('parties', where: 'id = ?', whereArgs: [id]);
    });
    await logActivity(
      businessId: bizId,
      category: 'khata',
      title: 'Moved party to Recycle bin: ${row['name']}',
    );
  }

  Future<void> deleteInvoice(String id) async {
    final database = await db;
    final rows = await database.query(
      'invoices',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final bizId = row['business_id'] as String;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'entity_type': 'invoice',
        'entity_id': id,
        'title': '${row['bill_no']} (${row['party_name']})',
        'subtitle': '${row['doc_type']} • ${row['grand_total']}',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('invoices', where: 'id = ?', whereArgs: [id]);
    });
    await logActivity(
      businessId: bizId,
      category: 'sales',
      title: 'Moved ${row['bill_no']} to Recycle bin',
    );
  }

  /// Loads per-invoice timeline history (always includes initial "Added" event).
  Future<List<InvoiceHistoryEvent>> loadInvoiceHistory(
    InvoiceRecord inv,
  ) async {
    final raw = await getKv('inv_history_${inv.id}');
    final events = <InvoiceHistoryEvent>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        events.addAll(
          decoded.map(
            (e) => InvoiceHistoryEvent.fromJson(e as Map<String, dynamic>),
          ),
        );
      } catch (_) {}
    }
    if (!events.any((e) => e.id == 'added_${inv.id}')) {
      events.insert(
        0,
        InvoiceHistoryEvent(
          id: 'added_${inv.id}',
          title: 'Added',
          actor: 'Owner',
          kind: 'added',
          amount: inv.grandTotal,
          timestamp: inv.createdAt,
        ),
      );
    }
    events.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return events;
  }

  /// Appends a timeline event to an invoice's persisted history.
  Future<void> appendInvoiceHistory(
    InvoiceRecord inv, {
    required String title,
    required String kind,
    required double amount,
    String actor = 'Owner',
    String note = '',
  }) async {
    final existing = await loadInvoiceHistory(inv);
    final updated = [
      InvoiceHistoryEvent(
        id: _uuid.v4(),
        title: title,
        actor: actor,
        kind: kind,
        amount: amount,
        timestamp: DateTime.now().millisecondsSinceEpoch,
        note: note,
      ),
      ...existing,
    ];
    await setKv(
      'inv_history_${inv.id}',
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
  }

  /// Cancels an active invoice/bill, restoring stock & reversing any credit due.
  Future<void> cancelInvoice(InvoiceRecord inv) async {
    if (inv.status == 'cancelled') return;
    final database = await db;
    await database.transaction((txn) async {
      await txn.update(
        'invoices',
        {'status': 'cancelled', 'due_amount': 0.0},
        where: 'id = ?',
        whereArgs: [inv.id],
      );
      if (inv.docType == 'invoice' || inv.docType == 'challan') {
        for (final it in inv.items) {
          if (it.productId.isNotEmpty) {
            await txn.rawUpdate(
              'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
              [it.qty, it.productId],
            );
          }
        }
      }
      if (inv.docType == 'invoice' &&
          inv.partyId != null &&
          inv.dueAmount > 0) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = MAX(0, balance - ?) WHERE id = ?',
          [inv.dueAmount, inv.partyId],
        );
      }
    });
    await appendInvoiceHistory(
      inv,
      title: 'Cancelled invoice',
      kind: 'cancelled',
      amount: inv.grandTotal,
    );
    await logActivity(
      businessId: inv.businessId,
      category: 'sales',
      title: 'Cancelled ${inv.billNo}',
    );
  }

  /// Creates a duplicate copy of an existing bill with the next sequential bill number.
  Future<InvoiceRecord> duplicateInvoice(
    InvoiceRecord src,
    BusinessProfile biz,
  ) async {
    final database = await db;
    final newId = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = ?',
      [biz.id, src.docType],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final prefix = switch (src.docType) {
      'estimate' => 'EST',
      'challan' => 'DC',
      'return' => 'RET',
      _ => 'INV',
    };
    final newBillNo = '$prefix-${seq.toString().padLeft(4, '0')}';
    final status = src.dueAmount <= 0.01
        ? 'paid'
        : (src.paidAmount > 0 ? 'partial' : 'unpaid');
    final itemsJson = jsonEncode(src.items.map((e) => e.toJson()).toList());

    await database.transaction((txn) async {
      await txn.insert('invoices', {
        'id': newId,
        'business_id': biz.id,
        'doc_type': src.docType,
        'bill_no': newBillNo,
        'party_id': src.partyId,
        'party_name': src.partyName,
        'subtotal': src.subtotal,
        'discount_total': src.discountTotal,
        'tax_total': src.taxTotal,
        'round_off': src.roundOff,
        'grand_total': src.grandTotal,
        'paid_amount': src.paidAmount,
        'due_amount': src.dueAmount,
        'status': status,
        'payment_modes': src.paymentModes,
        'items_json': itemsJson,
        'created_at': now,
      });

      if (src.docType == 'invoice' || src.docType == 'challan') {
        for (final it in src.items) {
          if (it.productId.isNotEmpty) {
            await txn.rawUpdate(
              'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
              [it.qty, it.productId],
            );
          }
        }
      }
      if (src.docType == 'invoice' &&
          src.partyId != null &&
          src.dueAmount > 0) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = balance + ? WHERE id = ?',
          [src.dueAmount, src.partyId],
        );
      }
    });

    final dup = InvoiceRecord(
      id: newId,
      businessId: biz.id,
      docType: src.docType,
      billNo: newBillNo,
      partyId: src.partyId,
      partyName: src.partyName,
      subtotal: src.subtotal,
      discountTotal: src.discountTotal,
      taxTotal: src.taxTotal,
      roundOff: src.roundOff,
      grandTotal: src.grandTotal,
      paidAmount: src.paidAmount,
      dueAmount: src.dueAmount,
      status: status,
      paymentModes: src.paymentModes,
      createdAt: now,
      items: src.items,
    );
    await appendInvoiceHistory(
      dup,
      title: 'Added',
      kind: 'added',
      amount: dup.grandTotal,
      note: 'Duplicated from ${src.billNo}',
    );
    await logActivity(
      businessId: biz.id,
      category: 'sales',
      title: 'Duplicated ${src.billNo} as $newBillNo',
    );
    return dup;
  }

  /// Issues a Credit Note or Debit Note against an existing invoice.
  Future<InvoiceRecord> issueInvoiceNote({
    required BusinessProfile biz,
    required InvoiceRecord sourceInv,
    required bool isCreditNote,
    required double amount,
    required String reason,
  }) async {
    final database = await db;
    final id = _uuid.v4();
    final now = DateTime.now().millisecondsSinceEpoch;
    final docType = isCreditNote ? 'return' : 'debit_note';
    final countRes = await database.rawQuery(
      'SELECT COUNT(*) as c FROM invoices WHERE business_id = ? AND doc_type = ?',
      [biz.id, docType],
    );
    final seq = ((countRes.first['c'] as int?) ?? 0) + 1;
    final billNo = isCreditNote
        ? 'CN-${seq.toString().padLeft(4, '0')}'
        : 'DN-${seq.toString().padLeft(4, '0')}';
    final noteLabel =
        '${isCreditNote ? 'Credit Note' : 'Debit Note'} (${sourceInv.billNo})${reason.isNotEmpty ? ': $reason' : ''}';
    final line = InvoiceLineRecord(
      name: noteLabel,
      unit: 'note',
      qty: 1,
      unitPrice: amount,
      lineTotal: amount,
    );

    await database.transaction((txn) async {
      await txn.insert('invoices', {
        'id': id,
        'business_id': biz.id,
        'doc_type': docType,
        'bill_no': billNo,
        'party_id': sourceInv.partyId,
        'party_name': sourceInv.partyName,
        'subtotal': amount,
        'discount_total': 0.0,
        'tax_total': 0.0,
        'round_off': 0.0,
        'grand_total': amount,
        'paid_amount': isCreditNote ? amount : 0.0,
        'due_amount': isCreditNote ? 0.0 : amount,
        'status': isCreditNote ? 'paid' : 'unpaid',
        'payment_modes': sourceInv.paymentModes,
        'items_json': jsonEncode([line.toJson()]),
        'created_at': now,
      });

      if (sourceInv.partyId != null) {
        final delta = isCreditNote ? -amount : amount;
        await txn.rawUpdate(
          'UPDATE parties SET balance = MAX(0, balance + ?) WHERE id = ?',
          [delta, sourceInv.partyId],
        );
      }
    });

    await appendInvoiceHistory(
      sourceInv,
      title: isCreditNote ? 'Credit note ($billNo)' : 'Debit note ($billNo)',
      kind: isCreditNote ? 'credit' : 'debit',
      amount: amount,
      note: reason,
    );
    await logActivity(
      businessId: biz.id,
      category: 'sales',
      title:
          'Issued ${isCreditNote ? 'Credit Note' : 'Debit Note'} $billNo for ${sourceInv.billNo}',
      detail: '${biz.currencySymbol}${amount.toStringAsFixed(2)}',
    );
    return InvoiceRecord(
      id: id,
      businessId: biz.id,
      docType: docType,
      billNo: billNo,
      partyId: sourceInv.partyId,
      partyName: sourceInv.partyName,
      subtotal: amount,
      discountTotal: 0,
      taxTotal: 0,
      roundOff: 0,
      grandTotal: amount,
      paidAmount: isCreditNote ? amount : 0,
      dueAmount: isCreditNote ? 0 : amount,
      status: isCreditNote ? 'paid' : 'unpaid',
      paymentModes: sourceInv.paymentModes,
      createdAt: now,
      items: [line],
    );
  }

  /// Updates an existing invoice's customer, items, discount, and payment mode cleanly.
  Future<void> correctInvoice({
    required InvoiceRecord original,
    required List<InvoiceLineRecord> updatedItems,
    required String? partyId,
    required String partyName,
    required String paymentModes,
    required double discountTotal,
    required bool markPaid,
  }) async {
    final database = await db;
    final sub = updatedItems.fold(0.0, (s, l) => s + l.lineTotal);
    final tax = updatedItems.fold(0.0, (s, l) => s + l.cgst + l.sgst + l.igst);
    final grand = max(0.0, sub - discountTotal);
    final paid = markPaid ? grand : 0.0;
    final due = max(0.0, ((grand - paid) * 100).round() / 100);
    final status = due <= 0.01 ? 'paid' : 'unpaid';

    await database.transaction((txn) async {
      // Restore old stock if invoice/challan
      if (original.docType == 'invoice' || original.docType == 'challan') {
        for (final it in original.items) {
          if (it.productId.isNotEmpty) {
            await txn.rawUpdate(
              'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
              [it.qty, it.productId],
            );
          }
        }
        for (final it in updatedItems) {
          if (it.productId.isNotEmpty) {
            await txn.rawUpdate(
              'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
              [it.qty, it.productId],
            );
          }
        }
      }
      // Adjust party balance diff
      if (original.docType == 'invoice' &&
          original.partyId != null &&
          original.dueAmount > 0) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = MAX(0, balance - ?) WHERE id = ?',
          [original.dueAmount, original.partyId],
        );
      }
      if (original.docType == 'invoice' && partyId != null && due > 0) {
        await txn.rawUpdate(
          'UPDATE parties SET balance = balance + ? WHERE id = ?',
          [due, partyId],
        );
      }

      await txn.update(
        'invoices',
        {
          'party_id': partyId,
          'party_name': partyName,
          'subtotal': sub,
          'discount_total': discountTotal,
          'tax_total': tax,
          'grand_total': grand,
          'paid_amount': paid,
          'due_amount': due,
          'status': status,
          'payment_modes': paymentModes,
          'items_json': jsonEncode(
            updatedItems.map((e) => e.toJson()).toList(),
          ),
        },
        where: 'id = ?',
        whereArgs: [original.id],
      );
    });

    await appendInvoiceHistory(
      original,
      title: 'Corrected invoice',
      kind: 'corrected',
      amount: grand,
    );
    await logActivity(
      businessId: original.businessId,
      category: 'sales',
      title: 'Corrected ${original.billNo}',
    );
  }

  Future<void> deleteExpense(String id) async {
    final database = await db;
    final rows = await database.query(
      'expenses',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final bizId = row['business_id'] as String;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'entity_type': 'expense',
        'entity_id': id,
        'title': row['category'],
        'subtitle': '${row['amount']} (${row['mode']})',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('expenses', where: 'id = ?', whereArgs: [id]);
    });
    await logActivity(
      businessId: bizId,
      category: 'books',
      title: 'Moved expense to Recycle bin: ${row['category']}',
    );
  }

  Future<String?> restoreFromRecycleBin(String binId) async {
    final database = await db;
    final rows = await database.query(
      'recycle_bin',
      where: 'id = ?',
      whereArgs: [binId],
    );
    if (rows.isEmpty) return null;
    final entry = rows.first;
    final entityType = entry['entity_type'] as String;
    final bizId = entry['business_id'] as String;
    final payload = Map<String, Object?>.from(
      jsonDecode(entry['payload_json'] as String) as Map,
    );
    final table = switch (entityType) {
      'product' => 'products',
      'party' => 'parties',
      'invoice' => 'invoices',
      'expense' => 'expenses',
      'offer' => 'offers',
      'staff' => 'staff_members',
      _ => '',
    };
    if (table.isEmpty) return null;

    await database.transaction((txn) async {
      await txn.insert(
        table,
        payload,
        conflictAlgorithm: sqf.ConflictAlgorithm.replace,
      );
      await txn.delete('recycle_bin', where: 'id = ?', whereArgs: [binId]);
    });
    await logActivity(
      businessId: bizId,
      category: 'settings',
      title: 'Restored ${entry['title']} from Recycle bin',
    );
    return entityType;
  }

  Future<void> purgeFromRecycleBin(String binId) async {
    final database = await db;
    await database.delete('recycle_bin', where: 'id = ?', whereArgs: [binId]);
  }

  Future<void> emptyRecycleBin(String businessId) async {
    final database = await db;
    await database.delete(
      'recycle_bin',
      where: 'business_id = ?',
      whereArgs: [businessId],
    );
    await logActivity(
      businessId: businessId,
      category: 'settings',
      title: 'Emptied Recycle bin',
    );
  }

  Future<List<StaffMember>> loadStaffMembers(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'staff_members',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'name COLLATE NOCASE ASC',
    );
    return rows
        .map(
          (r) => StaffMember(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            name: r['name'] as String,
            phone: r['phone'] as String,
            role: r['role'] as String,
            salaryType: r['salary_type'] as String,
            salaryAmount: (r['salary_amount'] as num).toDouble(),
            pinHash: r['pin_hash'] as String,
            isActive: (r['is_active'] as int) == 1,
            joinedAt: r['joined_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> saveStaffMember(StaffMember member, {String? newRawPin}) async {
    final database = await db;
    final isNew = member.id.isEmpty;
    final id = isNew ? _uuid.v4() : member.id;
    final pinHash = (newRawPin != null && newRawPin.trim().isNotEmpty)
        ? _hashPin(newRawPin.trim())
        : member.pinHash;

    await database.insert('staff_members', {
      'id': id,
      'business_id': member.businessId,
      'name': member.name,
      'phone': member.phone,
      'role': member.role,
      'salary_type': member.salaryType,
      'salary_amount': member.salaryAmount,
      'pin_hash': pinHash,
      'is_active': member.isActive ? 1 : 0,
      'joined_at': member.joinedAt,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);

    await logActivity(
      businessId: member.businessId,
      category: 'staff',
      title: isNew
          ? 'Added staff member: ${member.name}'
          : 'Updated staff member: ${member.name}',
      detail:
          '${member.role} • Salary ${member.salaryAmount.toStringAsFixed(0)}/${member.salaryType}',
    );
  }

  Future<void> deleteStaffMember(String id) async {
    final database = await db;
    final rows = await database.query(
      'staff_members',
      where: 'id = ?',
      whereArgs: [id],
    );
    if (rows.isEmpty) return;
    final row = rows.first;
    final bizId = row['business_id'] as String;
    await database.transaction((txn) async {
      await txn.insert('recycle_bin', {
        'id': _uuid.v4(),
        'business_id': bizId,
        'entity_type': 'staff',
        'entity_id': id,
        'title': row['name'],
        'subtitle': '${row['role']} • ${row['phone']}',
        'payload_json': jsonEncode(row),
        'deleted_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.delete('staff_members', where: 'id = ?', whereArgs: [id]);
    });
    await logActivity(
      businessId: bizId,
      category: 'staff',
      title: 'Moved staff to Recycle bin: ${row['name']}',
    );
  }

  Future<List<StaffAttendanceRecord>> loadAttendanceForDate(
    String businessId,
    String dateKey,
  ) async {
    final database = await db;
    final rows = await database.query(
      'staff_attendance',
      where: 'business_id = ? AND date_key = ?',
      whereArgs: [businessId, dateKey],
    );
    return rows
        .map(
          (r) => StaffAttendanceRecord(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            staffId: r['staff_id'] as String,
            dateKey: r['date_key'] as String,
            status: r['status'] as String,
            note: r['note'] as String,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList();
  }

  Future<List<StaffAttendanceRecord>> loadAttendanceForMonth(
    String businessId,
    String monthPrefix,
  ) async {
    final database = await db;
    final rows = await database.query(
      'staff_attendance',
      where: 'business_id = ? AND date_key LIKE ?',
      whereArgs: [businessId, '$monthPrefix%'],
    );
    return rows
        .map(
          (r) => StaffAttendanceRecord(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            staffId: r['staff_id'] as String,
            dateKey: r['date_key'] as String,
            status: r['status'] as String,
            note: r['note'] as String,
            updatedAt: r['updated_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> markStaffAttendance({
    required String businessId,
    required String staffId,
    required String dateKey,
    required String status,
    String note = '',
  }) async {
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final existing = await database.query(
      'staff_attendance',
      where: 'staff_id = ? AND date_key = ?',
      whereArgs: [staffId, dateKey],
      limit: 1,
    );
    final id = existing.isNotEmpty
        ? existing.first['id'] as String
        : _uuid.v4();
    await database.insert('staff_attendance', {
      'id': id,
      'business_id': businessId,
      'staff_id': staffId,
      'date_key': dateKey,
      'status': status,
      'note': note,
      'updated_at': now,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
  }

  Future<List<DayClosingRecord>> loadDayClosings(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'day_closings',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
    );
    return rows
        .map(
          (r) => DayClosingRecord(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            closingDate: r['closing_date'] as String,
            openingCash: (r['opening_cash'] as num).toDouble(),
            expectedCash: (r['expected_cash'] as num).toDouble(),
            countedCash: (r['counted_cash'] as num).toDouble(),
            difference: (r['difference'] as num).toDouble(),
            createdAt: r['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> saveDayClosing({
    required String businessId,
    required String closingDate,
    double openingCash = 0,
    required double expectedCash,
    required double countedCash,
  }) async {
    final database = await db;
    final diff = ((countedCash - expectedCash) * 100).roundToDouble() / 100;
    await database.insert('day_closings', {
      'id': _uuid.v4(),
      'business_id': businessId,
      'closing_date': closingDate,
      'opening_cash': openingCash,
      'expected_cash': expectedCash,
      'counted_cash': countedCash,
      'difference': diff,
      'created_at': DateTime.now().millisecondsSinceEpoch,
    });
    await logActivity(
      businessId: businessId,
      category: 'books',
      title: 'Closed Day ($closingDate)',
      detail:
          'Counted ${countedCash.toStringAsFixed(2)} • Diff ${diff.toStringAsFixed(2)}',
    );
  }

  Future<List<BankAccount>> loadBankAccounts(String businessId) async {
    final database = await db;
    var rows = await database.query(
      'bank_accounts',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at ASC',
    );
    if (rows.isEmpty) {
      await database.insert('bank_accounts', {
        'id': _uuid.v4(),
        'business_id': businessId,
        'name': 'Cash in Hand',
        'kind': 'cash',
        'account_no': '',
        'ifsc': '',
        'opening_balance': 0.0,
        'current_balance': 0.0,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      rows = await database.query(
        'bank_accounts',
        where: 'business_id = ?',
        whereArgs: [businessId],
        orderBy: 'created_at ASC',
      );
    }
    return rows
        .map(
          (r) => BankAccount(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            name: r['name'] as String,
            kind: r['kind'] as String,
            accountNo: r['account_no'] as String,
            ifsc: r['ifsc'] as String,
            openingBalance: (r['opening_balance'] as num).toDouble(),
            currentBalance: (r['current_balance'] as num).toDouble(),
            createdAt: r['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> saveBankAccount(BankAccount acc) async {
    final database = await db;
    final isNew = acc.id.isEmpty;
    final id = isNew ? _uuid.v4() : acc.id;
    await database.insert('bank_accounts', {
      'id': id,
      'business_id': acc.businessId,
      'name': acc.name,
      'kind': acc.kind,
      'account_no': acc.accountNo,
      'ifsc': acc.ifsc,
      'opening_balance': acc.openingBalance,
      'current_balance': isNew ? acc.openingBalance : acc.currentBalance,
      'created_at': acc.createdAt,
    }, conflictAlgorithm: sqf.ConflictAlgorithm.replace);
    await logActivity(
      businessId: acc.businessId,
      category: 'books',
      title: isNew
          ? 'Added ${acc.kind.toUpperCase()} account: ${acc.name}'
          : 'Updated account: ${acc.name}',
    );
  }

  Future<List<BankTransaction>> loadBankTransactions(String businessId) async {
    final database = await db;
    final rows = await database.query(
      'bank_transactions',
      where: 'business_id = ?',
      whereArgs: [businessId],
      orderBy: 'created_at DESC',
      limit: 200,
    );
    return rows
        .map(
          (r) => BankTransaction(
            id: r['id'] as String,
            businessId: r['business_id'] as String,
            accountId: r['account_id'] as String,
            txType: r['tx_type'] as String,
            amount: (r['amount'] as num).toDouble(),
            mode: r['mode'] as String,
            note: r['note'] as String,
            createdAt: r['created_at'] as int,
          ),
        )
        .toList();
  }

  Future<void> recordBankTransaction({
    required String businessId,
    required String accountId,
    required String txType, // 'in' | 'out'
    required double amount,
    required String mode,
    String note = '',
  }) async {
    final database = await db;
    final delta = txType == 'in' ? amount : -amount;
    await database.transaction((txn) async {
      await txn.insert('bank_transactions', {
        'id': _uuid.v4(),
        'business_id': businessId,
        'account_id': accountId,
        'tx_type': txType,
        'amount': amount,
        'mode': mode,
        'note': note,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      await txn.rawUpdate(
        'UPDATE bank_accounts SET current_balance = current_balance + ? WHERE id = ?',
        [delta, accountId],
      );
    });
    await logActivity(
      businessId: businessId,
      category: 'books',
      title: 'Bank/Cash ${txType.toUpperCase()} ${amount.toStringAsFixed(2)}',
      detail: note.isNotEmpty ? note : mode,
    );
  }

  Future<void> transferBetweenAccounts({
    required String businessId,
    required String fromAccountId,
    required String toAccountId,
    required double amount,
    String note = '',
  }) async {
    if (fromAccountId == toAccountId || amount <= 0) return;
    final database = await db;
    final now = DateTime.now().millisecondsSinceEpoch;
    await database.transaction((txn) async {
      await txn.insert('bank_transactions', {
        'id': _uuid.v4(),
        'business_id': businessId,
        'account_id': fromAccountId,
        'tx_type': 'transfer_out',
        'amount': amount,
        'mode': 'transfer',
        'note': note.isEmpty ? 'Contra transfer out' : note,
        'created_at': now,
      });
      await txn.insert('bank_transactions', {
        'id': _uuid.v4(),
        'business_id': businessId,
        'account_id': toAccountId,
        'tx_type': 'transfer_in',
        'amount': amount,
        'mode': 'transfer',
        'note': note.isEmpty ? 'Contra transfer in' : note,
        'created_at': now + 1,
      });
      await txn.rawUpdate(
        'UPDATE bank_accounts SET current_balance = current_balance - ? WHERE id = ?',
        [amount, fromAccountId],
      );
      await txn.rawUpdate(
        'UPDATE bank_accounts SET current_balance = current_balance + ? WHERE id = ?',
        [amount, toAccountId],
      );
    });
    await logActivity(
      businessId: businessId,
      category: 'books',
      title: 'Account contra transfer ${amount.toStringAsFixed(2)}',
      detail: note,
    );
  }

  Future<void> awardLoyaltyPoints(String partyId, int deltaPoints) async {
    final database = await db;
    await database.rawUpdate(
      'UPDATE parties SET loyalty_points = MAX(0, loyalty_points + ?) WHERE id = ?',
      [deltaPoints, partyId],
    );
  }

  Future<String> exportInvoicesCsv(String businessId) async {
    final invoices = await loadInvoices(businessId);
    final buf = StringBuffer(
      'bill_no,doc_type,date,party,subtotal,discount,tax,round_off,grand_total,paid,due,status,mode\n',
    );
    for (final i in invoices) {
      final dt = DateTime.fromMillisecondsSinceEpoch(i.createdAt)
          .toIso8601String();
      final party = i.partyName.replaceAll(',', ' ');
      buf.writeln(
        '${i.billNo},${i.docType},$dt,$party,${i.subtotal},${i.discountTotal},${i.taxTotal},${i.roundOff},${i.grandTotal},${i.paidAmount},${i.dueAmount},${i.status},${i.paymentModes}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_invoices_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  Future<String> exportPartiesCsv(String businessId) async {
    final parties = await loadParties(businessId);
    final buf = StringBuffer(
      'kind,name,phone,gstin,address,credit_limit,balance,loyalty_points\n',
    );
    for (final pt in parties) {
      buf.writeln(
        '${pt.kind},${pt.name.replaceAll(',', ' ')},${pt.phone},${pt.gstin},${pt.address.replaceAll(',', ' ')},${pt.creditLimit},${pt.balance},${pt.loyaltyPoints}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_parties_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  Future<String> exportExpensesCsv(String businessId) async {
    final expenses = await loadExpenses(businessId);
    final buf = StringBuffer('date,category,amount,mode,note\n');
    for (final e in expenses) {
      final dt = DateTime.fromMillisecondsSinceEpoch(e.createdAt)
          .toIso8601String();
      buf.writeln(
        '$dt,${e.category.replaceAll(',', ' ')},${e.amount},${e.mode},${e.note.replaceAll(',', ' ')}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_expenses_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  Future<String> exportPurchaseOrdersCsv(String businessId) async {
    final pos = await loadPurchaseOrders(businessId);
    final buf = StringBuffer(
      'po_number,date,supplier,status,items_count,total_amount,paid_amount\n',
    );
    for (final po in pos) {
      final dt = DateTime.fromMillisecondsSinceEpoch(po.createdAt)
          .toIso8601String();
      buf.writeln(
        '${po.poNumber},$dt,${po.supplierName.replaceAll(',', ' ')},${po.status},${po.items.length},${po.totalAmount},${po.paidAmount}',
      );
    }
    final dir = await getApplicationDocumentsDirectory();
    final outFile = File(
      p.join(
        dir.path,
        'khataone_purchase_orders_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await outFile.writeAsString(buf.toString());
    return outFile.path;
  }

  /// Merges records from another device without wiping existing shops or records.
  Future<int> mergeJsonSyncPayload(String jsonStr) async {
    final decoded = jsonDecode(jsonStr) as Map<String, dynamic>;
    if (decoded['app'] != 'KhataOne') {
      throw const FormatException('Not a valid KhataOne sync package');
    }
    final database = await db;
    int mergedRows = 0;
    await database.transaction((txn) async {
      for (final table in [
        'businesses',
        'products',
        'parties',
        'invoices',
        'expenses',
        'purchase_orders',
        'offers',
        'staff_members',
        'staff_attendance',
        'bank_accounts',
        'bank_transactions',
        'day_closings',
      ]) {
        final rows = decoded[table] as List<dynamic>?;
        if (rows == null) continue;
        for (final row in rows) {
          await txn.insert(
            table,
            Map<String, Object?>.from(row as Map),
            conflictAlgorithm: sqf.ConflictAlgorithm.replace,
          );
          mergedRows++;
        }
      }
    });
    return mergedRows;
  }

  Future<List<File>> listLocalBackupFiles() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'khataone_backups'));
    final files = <File>[];
    if (await backupDir.exists()) {
      for (final entity in backupDir.listSync()) {
        if (entity is File &&
            (entity.path.endsWith('.json') ||
                entity.path.endsWith('.khataone'))) {
          files.add(entity);
        }
      }
    }
    for (final entity in dir.listSync()) {
      if (entity is File &&
          entity.path.contains('khataone_backup_') &&
          (entity.path.endsWith('.json') ||
              entity.path.endsWith('.khataone'))) {
        files.add(entity);
      }
    }
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<int> getDatabaseFileSizeBytes() async {
    final dir = await getApplicationDocumentsDirectory();
    final f = File(p.join(dir.path, 'khataone.db'));
    if (!await f.exists()) return 0;
    return f.length();
  }
}
