import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/books/books_screen.dart';
import '../../features/books/day_book_cash_screens.dart';
import '../../features/home/home_dashboard_screen.dart';
import '../../features/import_export/csv_import_screen.dart';
import '../../features/inventory/purchase_orders_screen.dart';
import '../../features/inventory/stocktake_expiry_screen.dart';
import '../../features/khata/add_party_screen.dart';
import '../../features/khata/parties_screen.dart';
import '../../features/more/account_subscription_screens.dart';
import '../../features/more/data_sync_screens.dart';
import '../../features/more/growth_catalog_screens.dart';
import '../../features/more/more_hub_screen.dart';
import '../../features/more/ops_screens.dart';
import '../../features/offers/offers_loyalty_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/pos/barcode_scanner_screen.dart';
import '../../features/pos/cart_checkout_sheet.dart';
import '../../features/pos/home_pos_screen.dart';
import '../../features/printkit/invoice_templates_screen.dart';
import '../../features/printkit/print_labels_screen.dart';
import '../../features/printkit/printkit_screen.dart';
import '../../features/products/add_edit_product_screen.dart';
import '../../features/products/product_detail_screen.dart';
import '../../features/products/products_screen.dart';
import '../../features/products/ready_list_screen.dart';
import '../../features/products/set_prices_screen.dart';
import '../../features/reports/tax_reports_screen.dart';
import '../../features/sales/documents_screen.dart';
import '../../features/sales/invoice_detail_screen.dart';
import '../../features/sales/sales_screen.dart';
import '../../features/settings/businesses_screen.dart';
import '../../features/settings/hardware_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/settings/staff_pins_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/staff/staff_screen.dart';
import '../models/models.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => AppShell(navigationShell: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (_, __) => const HomeDashboardScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/products',
              builder: (_, __) => const ProductsScreen(),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/sales', builder: (_, __) => const SalesScreen()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/more', builder: (_, __) => const MoreHubScreen()),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/pos',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => Scaffold(
        appBar: AppBar(title: const Text('Quick Sale / POS')),
        body: const HomePosScreen(),
      ),
    ),
    GoRoute(
      path: '/khata',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const PartiesScreen(),
    ),
    GoRoute(
      path: '/party-form',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => AddPartyScreen(
        initialKind: state.uri.queryParameters['kind'] ?? 'customer',
        existing: state.extra as PartyAccount?,
      ),
    ),
    GoRoute(
      path: '/onboarding',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const OnboardingScreen(),
    ),
    GoRoute(
      path: '/ready-list',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => ReadyListScreen(
        initialNiche: state.uri.queryParameters['niche'],
        fromOnboarding: state.uri.queryParameters['onboarding'] == '1',
      ),
    ),
    GoRoute(
      path: '/product-form',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          AddEditProductScreen(existing: state.extra as ProductItem?),
    ),
    GoRoute(
      path: '/product-detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          ProductDetailScreen(product: state.extra as ProductItem),
    ),
    GoRoute(
      path: '/set-prices',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const SetPricesScreen(),
    ),
    GoRoute(
      path: '/cart',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const CartScreen(),
    ),
    GoRoute(
      path: '/scanner',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => BarcodeScannerScreen(
        returnCodeOnly: state.uri.queryParameters['pick'] == '1',
      ),
    ),
    GoRoute(
      path: '/books',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const BooksScreen(),
    ),
    GoRoute(
      path: '/printkit',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const PrintKitScreen(),
    ),
    GoRoute(
      path: '/invoice-templates',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          InvoiceTemplatesScreen(previewInvoice: state.extra as InvoiceRecord?),
    ),
    GoRoute(
      path: '/invoice-detail',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) =>
          InvoiceDetailScreen(invoice: state.extra as InvoiceRecord),
    ),
    GoRoute(
      path: '/profile',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const ProfileEditorScreen(),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/documents',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const DocumentsScreen(),
    ),
    GoRoute(
      path: '/purchase-orders',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const PurchaseOrdersScreen(),
    ),
    GoRoute(
      path: '/stocktake',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const StocktakeExpiryScreen(),
    ),
    GoRoute(
      path: '/csv-import',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const CsvImportScreen(),
    ),
    GoRoute(
      path: '/businesses',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const BusinessesScreen(),
    ),
    GoRoute(
      path: '/tax-reports',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const TaxReportsScreen(),
    ),
    GoRoute(
      path: '/offers',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, state) => OffersLoyaltyScreen(
        initialTab: state.uri.queryParameters['tab'] ?? 'offers',
      ),
    ),
    GoRoute(
      path: '/staff-pins',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const StaffPinsScreen(),
    ),
    GoRoute(
      path: '/staff',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const StaffScreen(),
    ),
    GoRoute(
      path: '/app-lock',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const AppLockScreen(),
    ),
    GoRoute(
      path: '/attendance',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const AttendanceSalaryScreen(),
    ),
    GoRoute(
      path: '/activity-log',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const ActivityLogScreen(),
    ),
    GoRoute(
      path: '/recycle-bin',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const RecycleBinScreen(),
    ),
    GoRoute(
      path: '/hardware',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const HardwareScreen(),
    ),
    GoRoute(
      path: '/notifications',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const NotificationsScreen(),
    ),
    GoRoute(
      path: '/backup',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const BackupRestoreScreen(),
    ),
    GoRoute(
      path: '/export-all',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const ExportAllDataScreen(),
    ),
    GoRoute(
      path: '/sync',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const MultiDeviceSyncScreen(),
    ),
    GoRoute(
      path: '/day-book',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const DayBookScreen(),
    ),
    GoRoute(
      path: '/cash-bank',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const CashBankScreen(),
    ),
    GoRoute(
      path: '/reports',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const ReportsHubScreen(),
    ),
    GoRoute(
      path: '/refer',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const ReferEarnScreen(),
    ),
    GoRoute(
      path: '/online-catalog',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const OnlineCatalogScreen(),
    ),
    GoRoute(
      path: '/print-labels',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const PrintLabelsScreen(),
    ),
    GoRoute(
      path: '/store-connect',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const StoreConnectScreen(),
    ),
    GoRoute(
      path: '/help',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const HelpSupportScreen(),
    ),
    GoRoute(
      path: '/about',
      parentNavigatorKey: _rootNavigatorKey,
      builder: (_, __) => const AboutAppScreen(),
    ),
  ],
);
