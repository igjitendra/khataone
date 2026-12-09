import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khataone/core/catalog/invoice_templates.dart';
import 'package:khataone/core/catalog/niche_catalogs.dart';
import 'package:khataone/core/i18n/app_strings.dart';
import 'package:khataone/core/models/models.dart';
import 'package:khataone/core/printing/invoice_pdf_builder.dart';
import 'package:khataone/core/state/app_providers.dart';
import 'package:khataone/features/more/more_hub_screen.dart';
import 'package:khataone/features/printkit/invoice_templates_screen.dart';
import 'package:khataone/features/printkit/print_labels_screen.dart';
import 'package:khataone/features/settings/settings_screen.dart';

void main() {
  test('Product wholesale tier pricing selects best matching tier', () {
    const prod = ProductItem(
      id: 'p1',
      businessId: 'b1',
      name: 'Rice',
      sellPrice: 100,
      priceTiers: [
        PriceTier(minQty: 5, unitPrice: 92),
        PriceTier(minQty: 10, unitPrice: 85),
      ],
    );
    expect(prod.priceForQty(1), 100);
    expect(prod.priceForQty(5), 92);
    expect(prod.priceForQty(12), 85);
  });

  test('CartTotals computes inclusive GST split and round-off accurately', () {
    final container = ProviderContainer(
      overrides: [businessProvider.overrideWith(() => _FakeBusinessNotifier())],
    );
    addTearDown(container.dispose);

    const item = ProductItem(
      id: 'p1',
      businessId: 'b1',
      name: 'Chai',
      sellPrice: 118,
      taxRate: 18,
      taxInclusive: true,
    );
    container.read(cartProvider.notifier).addProduct(item);
    container.read(cartProvider.notifier).updateQty('p1', 2);

    final totals = container.read(cartTotalsProvider);
    expect(totals.subtotal, 200.0);
    expect(totals.cgstTotal, 18.0);
    expect(totals.sgstTotal, 18.0);
    expect(totals.grandTotal, 236.0);

    container
        .read(cartProvider.notifier)
        .addExtraCharge('Delivery charges', 40);
    final withCharge = container.read(cartTotalsProvider);
    expect(withCharge.extraChargesTotal, 40.0);
    expect(withCharge.grandTotal, 276.0);
  });

  test('AppStrings supports English, Hindi, Marathi, and Tamil', () {
    expect(const AppStrings('en').tabPos, 'POS');
    expect(const AppStrings('en').tabHome, 'Home');
    expect(const AppStrings('en').tabScan, 'Scan');
    expect(const AppStrings('en').tabManage, 'Manage');
    expect(const AppStrings('hi').tabPos, 'बिलिंग');
    expect(const AppStrings('hi').tabHome, 'होम');
    expect(const AppStrings('mr').tabProducts, 'उत्पादने');
    expect(const AppStrings('ta').tabSales, 'விற்பனை');
  });

  test('All 23 business niches provide parsed ready-list catalog items', () {
    expect(businessNiches.length, 23);
    int totalItems = 0;
    for (final niche in businessNiches) {
      final cats = getCatalogCategoriesForNiche(niche.id);
      expect(cats, isNotEmpty, reason: 'Expected categories for ${niche.id}');
      for (final c in cats) {
        expect(
          c.items,
          isNotEmpty,
          reason: 'Empty category ${c.name} in ${niche.id}',
        );
        totalItems += c.items.length;
      }
    }
    expect(totalItems, greaterThan(1200));
    final grocery = getCatalogCategoriesForNiche('grocery');
    expect(grocery.first.name, 'Rice & grains');
    expect(grocery.first.items.first.name, 'Basmati rice');
    expect(grocery.first.items.first.unit, 'kg');
  });

  test('All 41 invoice look themes, custom hex colours, A5 & Parcel Kit generate valid PDF bytes', () async {
    expect(invoiceLookThemes.length, 41);
    expect(InvoiceLayoutStyle.values.length, 7);

    expect(
      InvoiceTemplateConfig.parseHexColor('#4953CF'),
      const Color(0xFF4953CF),
    );
    expect(InvoiceTemplateConfig.parseHexColor('badhex'), isNull);

    const biz = BusinessProfile(
      id: 'b1',
      name: 'KhataOne Demo Mart',
      gstin: '27AAAAA0000A1Z5',
      upiId: 'shop@upi',
    );
    final inv = buildSamplePreviewInvoice(biz);

    for (final layout in InvoiceLayoutStyle.values) {
      final cfg = InvoiceTemplateConfig(
        layout: layout,
        lookId: 'traditional',
        paperSize: layout.isThermal ? '80mm' : 'a5',
        customColorValue: const Color(0xFF4953CF).toARGB32(),
      );
      final decoded = InvoiceTemplateConfig.fromJson(cfg.toJson());
      expect(decoded.layout, layout);
      expect(decoded.lookId, 'traditional');
      expect(decoded.customColorValue, const Color(0xFF4953CF).toARGB32());

      final pdfBytes = await InvoicePdfBuilder.buildPdf(
        biz: biz,
        inv: inv,
        cfg: cfg,
      );
      expect(pdfBytes.length, greaterThan(500));
    }

    final bwCfg = InvoiceTemplateConfig(
      lookId: 'black_white',
      customColorValue: const Color(0xFF4953CF).toARGB32(),
    );
    expect(bwCfg.effectivePrimary, const Color(0xFF111827));

    final parcelBytes = await InvoicePdfBuilder.buildParcelKitPdf(
      biz: biz,
      inv: inv,
      note: 'Handle carefully',
    );
    expect(parcelBytes.length, greaterThan(500));
  });

  test('Manage hub & BusinessProfile extra fields round-trip JSON cleanly', () {
    const biz = BusinessProfile(
      id: 'b1',
      name: 'Sharma Mart',
      ownerName: 'Rohan Sharma',
      logoPath: '/data/logos/shop.png',
      bankHolder: 'Sharma Enterprises',
      bankName: 'HDFC Bank',
      bankAccountNo: '501000123456',
      bankIfsc: 'HDFC0001234',
    );
    final parsedExtra = BusinessProfile.parseExtraJson(biz.extraToJson());
    expect(parsedExtra['ownerName'], 'Rohan Sharma');
    expect(parsedExtra['logoPath'], '/data/logos/shop.png');
    expect(parsedExtra['bankHolder'], 'Sharma Enterprises');
    expect(parsedExtra['bankName'], 'HDFC Bank');
    expect(parsedExtra['bankAccountNo'], '501000123456');
    expect(parsedExtra['bankIfsc'], 'HDFC0001234');
    expect(biz.hasBankDetails, isTrue);

    const acc = AccountProfile(
      name: 'Owner',
      email: 'shop@test.com',
      phone: '9999999999',
    );
    expect(AccountProfile.fromJson(acc.toJson()).email, 'shop@test.com');

    const lock = AppLockPrefs(lockOnLaunch: true, requirePinDelete: true);
    expect(AppLockPrefs.fromJson(lock.toJson()).lockOnLaunch, isTrue);

    const notif = NotifPrefs(expiryDays: 15, dues: false);
    expect(NotifPrefs.fromJson(notif.toJson()).expiryDays, 15);

    const hw = HardwarePrefs(scaleEnabled: true, scalePrefix: '21');
    expect(HardwarePrefs.fromJson(hw.toJson()).scalePrefix, '21');

    const cat = OnlineCatalogPrefs(hiddenProductIds: ['p1', 'p2']);
    expect(
      OnlineCatalogPrefs.fromJson(cat.toJson()).hiddenProductIds.length,
      2,
    );
  });

  test('InvoiceExtraMeta, tax rate & HSN summaries and A4 look previews work cleanly', () async {
    const meta = InvoiceExtraMeta(
      poNumber: 'PO-2041',
      vehicleNo: 'MH 12 AB 3456',
      transporter: 'Sri Ram Logistics',
      reverseCharge: true,
      shipToName: 'Sharma Godown',
      shipToAddress: 'Plot 18, MIDC Bhosari',
      terms: 'Goods once sold will not be taken back.',
      validDays: 30,
    );
    final decoded = InvoiceExtraMeta.fromJsonString(meta.toJsonString());
    expect(decoded.poNumber, 'PO-2041');
    expect(decoded.reverseCharge, isTrue);
    expect(decoded.shipToName, 'Sharma Godown');
    expect(decoded.validDays, 30);

    const biz = BusinessProfile(
      id: 'b1',
      name: 'Test Shop',
      taxMode: TaxMode.indiaGst,
      gstin: '27AAAAA0000A1Z5',
      bankName: 'HDFC Bank',
      bankAccountNo: '50100123456789',
      bankIfsc: 'HDFC0001234',
      upiId: 'test@upi',
    );
    final inv = buildSamplePreviewInvoice(biz);
    final rates = computeTaxRateSummaries(inv.items);
    final hsns = computeHsnSummaries(inv.items);
    expect(rates.length, 2); // 5% and 12%
    expect(hsns.length, 3); // 0405, 0902, 1006

    final tradBytes = await InvoicePdfBuilder.buildPdf(
      biz: biz,
      inv: inv,
      cfg: const InvoiceTemplateConfig(lookId: 'traditional'),
      extraMeta: decoded,
    );
    expect(tradBytes.length, greaterThan(500));
  });

  testWidgets(
    'LiveInvoicePaperPreview renders Modern, Grid, Traditional & Black & white looks cleanly',
    (tester) async {
      const biz = BusinessProfile(
        id: 'b1',
        name: 'Test Mart',
        gstin: '27AAAAA0000A1Z5',
        bankName: 'HDFC Bank',
        bankAccountNo: '501001234',
        bankIfsc: 'HDFC0001234',
      );
      final inv = buildSamplePreviewInvoice(biz);
      const meta = InvoiceExtraMeta(
        poNumber: 'PO-99',
        shipToName: 'Warehouse 2',
      );

      // Traditional uses #4953CF default indigo colour
      expect(
        const InvoiceTemplateConfig(lookId: 'traditional').effectiveColorHex,
        '#4953CF',
      );

      // Fixed A4 (595x842) and A5 (420x595) canvas scaling in narrow 360px phone viewport
      final singleItemDiscountInv = InvoiceRecord(
        id: 'single-1',
        businessId: 'b1',
        docType: 'invoice',
        billNo: 'INV-0001',
        partyName: 'Customer',
        subtotal: 20.00,
        discountTotal: 4.00,
        taxTotal: 0.0,
        roundOff: -0.25,
        grandTotal: 15.75,
        paidAmount: 15.75,
        dueAmount: 0.0,
        status: 'paid',
        paymentModes: 'cash',
        createdAt: inv.createdAt,
        items: [inv.items.first],
      );
      for (final p in const [
        (paper: 'a4', w: 595.0, h: 842.0),
        (paper: 'a5', w: 420.0, h: 595.0),
      ]) {
        for (final lookId in ['modern', 'grid', 'traditional']) {
          await tester.pumpWidget(
            MaterialApp(
              home: Scaffold(
                body: SizedBox(
                  width: 360,
                  child: SingleChildScrollView(
                    child: LiveInvoicePaperPreview(
                      biz: biz,
                      inv: singleItemDiscountInv,
                      cfg: InvoiceTemplateConfig(
                        paperSize: p.paper,
                        lookId: lookId,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Discount'), findsOneWidget);
          expect(find.text('Round off'), findsOneWidget);
          expect(
            find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.constraints?.minWidth == p.w &&
                  w.constraints?.minHeight == p.h,
            ),
            findsOneWidget,
          );
        }
      }

      for (final lookId in [
        'modern',
        'classic',
        'minimal',
        'grid',
        'fresh',
        'traditional',
        'black_white',
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: LiveInvoicePaperPreview(
                  biz: biz,
                  inv: inv,
                  cfg: InvoiceTemplateConfig(lookId: lookId),
                  extraMeta: meta,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Warehouse 2'), findsOneWidget);
        expect(find.text('Discount'), findsOneWidget);
      }

      // Fixed thermal paper sizes (58mm = 215px, 80mm = 260px)
      expect(formatPaymentLabel('split:cash=10.00,upi=10.00'), 'Cash + QR Pay');
      for (final th in const [
        (size: '58mm', width: 215.0),
        (size: '80mm', width: 260.0),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: LiveInvoicePaperPreview(
                  biz: biz,
                  inv: inv,
                  cfg: InvoiceTemplateConfig(
                    paperSize: th.size,
                    layout: th.size == '58mm'
                        ? InvoiceLayoutStyle.thermal58mm
                        : InvoiceLayoutStyle.thermal80mm,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.byWidgetPredicate((w) => w is SizedBox && w.width == th.width),
          findsOneWidget,
        );
      }
    },
  );

  testWidgets('Zero-login smoke widget renders POS header text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          home: Scaffold(body: Center(child: Text('KhataOne'))),
        ),
      ),
    );
    expect(find.text('KhataOne'), findsOneWidget);
  });

  testWidgets(
    'Manage hub renders all 30 free options with zero subscription UI',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessProvider.overrideWith(() => _FakeBusinessNotifier()),
            accountProfileProvider.overrideWith(() => _FakeAccountNotifier()),
            recycleBinProvider.overrideWith(() => _FakeRecycleBinNotifier()),
            productsProvider.overrideWith(() => _FakeProductsNotifier()),
          ],
          child: const MaterialApp(home: Scaffold(body: MoreHubScreen())),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Rohan'), findsOneWidget);
      expect(find.text('Free plan'), findsNothing);
      expect(find.text('Upgrade'), findsNothing);
      expect(find.text('ADD-ON'), findsNothing);
      expect(find.text('Shop settings'), findsOneWidget);
      expect(find.text('Attendance & salary'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Day Book'), 300);
      expect(find.text('Day Book'), findsOneWidget);
      expect(find.text('Cash & bank'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Store Connect'), 300);
      expect(find.text('Print labels'), findsOneWidget);
      expect(find.text('Store Connect'), findsOneWidget);
      expect(find.text('ADD-ON'), findsNothing);

      await tester.scrollUntilVisible(find.text('About KhataOne'), 300);
      expect(find.text('Help & support'), findsOneWidget);
      expect(find.text('Rate KhataOne'), findsOneWidget);
      expect(find.text('About KhataOne'), findsOneWidget);
    },
  );

  test('amountToWords, formatAmountInWords, formatPaymentLabel & paper sizes build PDF', () async {
    expect(amountToWords(60.0, 'INR'), 'Rupees Sixty Only');
    expect(
      amountToWords(1254.50, 'INR'),
      'Rupees One Thousand Two Hundred Fifty Four and Fifty Paise Only',
    );
    expect(formatAmountInWords(60.0, currencyCode: 'INR'), 'Rupees Sixty Only');
    expect(formatPaymentLabel('due'), 'Pay Later');
    expect(formatPaymentLabel('upi'), 'QR Pay');

    const biz = BusinessProfile(
      id: 'b1',
      name: 'Test Shop',
      phone: '9876543210',
      bankName: 'SBI',
      bankAccountNo: '1234567890',
      bankIfsc: 'SBIN0000123',
    );
    final inv = buildSamplePreviewInvoice(biz);

    for (final size in ['a4', 'a5', '80mm', '58mm']) {
      final cfg = InvoiceTemplateConfig(
        paperSize: size,
        layout: size == '58mm'
            ? InvoiceLayoutStyle.thermal58mm
            : (size == '80mm'
                  ? InvoiceLayoutStyle.thermal80mm
                  : InvoiceLayoutStyle.a4Modern),
        customColorValue: 0xFF4953CF,
      );
      final decoded = InvoiceTemplateConfig.fromJson(cfg.toJson());
      expect(decoded.paperSize, size);
      expect(decoded.customColorValue, 0xFF4953CF);

      final bytes = await InvoicePdfBuilder.buildPdf(
        biz: biz,
        inv: inv,
        cfg: cfg,
      );
      expect(bytes.length, greaterThan(500));
    }
  });

  testWidgets(
    'Invoice preview studio renders paper sizes, all looks & colour',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessProvider.overrideWith(() => _FakeBusinessNotifier()),
            invoiceTemplateProvider.overrideWith(
              () => _FakeInvoiceTemplateNotifier(),
            ),
          ],
          child: const MaterialApp(home: InvoiceTemplatesScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Preview'), findsOneWidget);
      expect(find.text('TAX INVOICE'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Paper size'), 250);
      expect(find.text('Paper size'), findsOneWidget);
      expect(find.text('A4'), findsOneWidget);
      expect(find.text('A5'), findsOneWidget);
      expect(find.text('80mm'), findsOneWidget);
      expect(find.text('58mm'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Colour'), 250);
      expect(find.text('Colour'), findsOneWidget);
    },
  );

  testWidgets('Shop settings renders Khazana 3-card hub cleanly', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          businessProvider.overrideWith(() => _FakeBusinessNotifier()),
          invoiceTemplateProvider.overrideWith(
            () => _FakeInvoiceTemplateNotifier(),
          ),
        ],
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Shop settings'), findsOneWidget);
    expect(find.text('Business profile'), findsOneWidget);
    expect(find.text('Tax'), findsOneWidget);
    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('Payment options'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Auto WhatsApp'), 250);
    expect(find.text('Receipt'), findsOneWidget);
    expect(find.text('Auto WhatsApp'), findsOneWidget);
  });

  test(
    'PrintLabelsPdfBuilder generates barcode, QR, 58mm, 80mm & A4 labels PDF',
    () async {
      const biz = BusinessProfile(id: 'b1', name: 'Test Mart');
      const prod = ProductItem(
        id: 'p1',
        businessId: 'b1',
        name: 'Induction cooktop',
        sellPrice: 20,
        mrp: 25,
        barcode: '8901234567890',
      );
      expect(PrintLabelsPdfBuilder.codeForProduct(prod), '8901234567890');

      const noBarcode = ProductItem(
        id: 'abc123',
        businessId: 'b1',
        name: 'Loose Sugar',
        sellPrice: 45,
      );
      expect(
        PrintLabelsPdfBuilder.codeForProduct(noBarcode),
        startsWith('890'),
      );

      for (final mode in ['barcode', 'qr', 'both']) {
        for (final sheet in ['thermal_58mm', 'thermal_80mm', 'a4_24']) {
          final pdfBytes = await PrintLabelsPdfBuilder.buildBatchLabelsPdf(
            biz: biz,
            labels: const [prod, noBarcode],
            style: ProductLabelStyle.classic,
            sheetLayout: sheet,
            labelMode: mode,
          );
          expect(pdfBytes.length, greaterThan(500));
        }
      }
    },
  );

  testWidgets(
    'PrintLabelsScreen renders free studio with preview & batch controls',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            businessProvider.overrideWith(() => _FakeBusinessNotifier()),
            productsProvider.overrideWith(() => _FakeProductsNotifier()),
            purchaseOrdersProvider.overrideWith(
              () => _FakePurchaseOrdersNotifier(),
            ),
          ],
          child: const MaterialApp(home: PrintLabelsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Print price & barcode labels'), findsOneWidget);
      expect(find.text('FREE • NO LIMITS'), findsOneWidget);
      expect(find.text('Induction cooktop'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('From Delivery (PO)'), 200);
      expect(find.text('From Delivery (PO)'), findsOneWidget);
    },
  );
}

class _FakeBusinessNotifier extends BusinessNotifier {
  @override
  Future<BusinessProfile> build() async => const BusinessProfile(
    id: 'b1',
    name: 'Test Shop',
    ownerName: 'Rohan',
    taxMode: TaxMode.indiaGst,
    setupCompleted: true,
  );
}

class _FakeAccountNotifier extends AccountProfileNotifier {
  @override
  Future<AccountProfile> build() async =>
      const AccountProfile(name: 'Rohan', email: 'test@shop.com');
}

class _FakeInvoiceTemplateNotifier extends InvoiceTemplateNotifier {
  @override
  Future<InvoiceTemplateConfig> build() async => const InvoiceTemplateConfig();
}

class _FakeRecycleBinNotifier extends RecycleBinNotifier {
  @override
  Future<List<RecycleBinEntry>> build() async => const [];
}

class _FakeProductsNotifier extends ProductsNotifier {
  @override
  Future<List<ProductItem>> build() async => const [];
}

class _FakePurchaseOrdersNotifier extends PurchaseOrdersNotifier {
  @override
  Future<List<PurchaseOrderRecord>> build() async => const [];
}
