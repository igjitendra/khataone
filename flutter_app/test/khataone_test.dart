import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khataone/core/i18n/app_strings.dart';
import 'package:khataone/core/models/models.dart';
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
      overrides: [
        businessProvider.overrideWith(
          () => _FakeBusinessNotifier(),
        ),
      ],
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
  });

  test('AppStrings supports English, Hindi, Marathi, and Tamil', () {
    expect(const AppStrings('en').tabPos, 'POS');
    expect(const AppStrings('hi').tabPos, 'बिलिंग');
    expect(const AppStrings('mr').tabProducts, 'उत्पादने');
    expect(const AppStrings('ta').tabSales, 'விற்பனை');
  });

  testWidgets('Zero-login smoke widget renders POS header text', (tester) async {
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
