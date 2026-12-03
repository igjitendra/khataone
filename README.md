# KhataOne — 100% Offline-First, Zero-Login POS & Khata App

Single-codebase **Flutter + Rust** application designed for **Android, iPhone (iOS), macOS, Windows, and Linux** with **no login or cloud account required**.

## Project Layout

- `rust_core/` — Rust business, tax, print, backup, and SQLite (WAL + FTS5) engine with C-ABI FFI (`src/ffi.rs`):
  - `src/db/`: SQLite schema (`businesses`, `products`, `price_tiers`, `stock_batches`, `stock_movements`, `parties`, `accounts`, `invoices`, `invoice_items`, `payments`, `expenses`, `day_closings`, `offers`, `print_templates`, `staff_pins`) + ACID transactional repository.
  - `src/tax/`: India GST (CGST+SGST / IGST, Cess, GSTIN validation), UAE VAT, and Saudi ZATCA Phase 1 TLV Base64 QR generator.
  - `src/pos/`: Wholesale tier pricing, cart math, round-off, and NPCI UPI QR deep-link builder.
  - `src/print_engine/`: ESC/POS (58mm/80mm + cash drawer kick) and TSPL barcode label generator.
  - `src/backup/`: Zstandard (`.khataone`) compressed local backup & restore.
- `flutter_app/` — Single cross-platform Flutter UI codebase (`flutter_riverpod`, `go_router`, `sqflite` + `sqflite_common_ffi`, `qr_flutter`, `mobile_scanner`, `printing`/`pdf`, `share_plus`):
  - **Zero Login**: Opens directly into the local workspace (`My Shop`) with an optional Quick Setup dialog.
  - **Screens Implemented**:
    - `AppShell` (Adaptive BottomBar on Mobile + NavigationRail on Desktop + English/Hindi toggle + Light/Dark theme + AppBar Business Switcher)
    - `HomePosScreen` (Category filter, search, camera/USB scanner, responsive grid, Desktop split-pane cart / Mobile bottom cart bar)
    - `CartCheckoutPanel` (Qty stepper, customer selector, IGST toggle, Invoice / Estimate / Challan mode selector, Cash/UPI QR/Card/Udhar checkout, PDF & ESC/POS receipt)
    - `BarcodeScannerScreen` (Mobile camera + Desktop USB HID / manual input)
    - `ProductsScreen` & `AddEditProductScreen` (Stock badges, GST slabs, HSN, SKU, barcode, cost/sell/MRP, batch/expiry)
    - `SalesScreen` (Sales summary, bill status, itemized detail sheet, Return & Restock action)
    - `DocumentsScreen` (Estimates, Delivery Challans & Returns Hub + 1-tap Convert to Invoice)
    - `PurchaseOrdersScreen` (Supplier Purchase Orders & Receive Stock into inventory)
    - `StocktakeExpiryScreen` (Physical Stocktake reconciliation & Low-stock/Expiry tracker)
    - `CsvImportScreen` (Offline CSV product catalog import & export)
    - `PartiesScreen` (Customers Receivable & Suppliers Payable khata + Payment In/Out settlement)
    - `BusinessesScreen` (Multi-Business local workspace switcher, zero login)
    - `TaxReportsScreen` (GST Slab GSTR-1/3B breakdown, HSN summary, Saudi ZATCA TLV QR & CSV export)
    - `OffersLoyaltyScreen` (Offline discount rules & automatic customer loyalty points)
    - `StaffPinsScreen` & `_LocalPinLockScreen` (Optional SHA-256 local counter PIN lock, zero login)
    - `MoreHubScreen`, `BooksScreen` (P&L, Expenses, Close Day Cash Reconciliation), `PrintKitScreen` (Barcode/QR label PDF + Wi-Fi ESC/POS port `9100` test), `SettingsScreen` (Profile, Tax Mode, GSTIN check, UPI ID, Offline Backup export & `.json` restore).

## Building & Running (Desktop / CI)

### 1. Test & Compile Rust Core
```bash
cd rust_core
cargo test
cargo build --release
```

### 2. Initialize Platform Runners & Run Flutter App
In `flutter_app/`, generate platform folders once using Flutter SDK:
```bash
cd flutter_app
flutter create --platforms=android,ios,macos,windows,linux .
flutter pub get
flutter run
```
