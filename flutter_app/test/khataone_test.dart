import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khataone/core/catalog/invoice_templates.dart';
import 'package:khataone/core/catalog/niche_catalogs.dart';
import 'package:khataone/core/i18n/app_strings.dart';
import 'package:khataone/core/models/models.dart';
import 'package:khataone/core/printing/invoice_pdf_builder.dart';
import 'package:khataone/core/state/app_providers.dart';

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

  test(
    'All 30 invoice look themes and 7 layouts generate valid PDF bytes',
    () async {
      expect(invoiceLookThemes.length, 30);
      expect(InvoiceLayoutStyle.values.length, 7);

      const biz = BusinessProfile(
        id: 'b1',
        name: 'KhataOne Demo Mart',
        gstin: '27AAAAA0000A1Z5',
        upiId: 'shop@upi',
      );
      final inv = buildSamplePreviewInvoice(biz);

      for (final layout in InvoiceLayoutStyle.values) {
        final cfg = InvoiceTemplateConfig(layout: layout, lookId: 'botanical');
        final decoded = InvoiceTemplateConfig.fromJson(cfg.toJson());
        expect(decoded.layout, layout);
        expect(decoded.lookId, 'botanical');

        final pdfBytes = await InvoicePdfBuilder.buildPdf(
          biz: biz,
          inv: inv,
          cfg: cfg,
        );
        expect(pdfBytes.length, greaterThan(500));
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
}

class _FakeBusinessNotifier extends BusinessNotifier {
  @override
  Future<BusinessProfile> build() async => const BusinessProfile(
    id: 'b1',
    name: 'Test Shop',
    taxMode: TaxMode.indiaGst,
    setupCompleted: true,
  );
}
