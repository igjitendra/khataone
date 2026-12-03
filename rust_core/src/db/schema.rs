use crate::error::Result;
use rusqlite::Connection;

pub const SCHEMA_VERSION: i32 = 1;

/// Initializes SQLite in WAL mode with foreign keys and creates all KhataOne offline tables.
pub fn init_schema(conn: &Connection) -> Result<()> {
    conn.execute_batch(
        r#"
        PRAGMA journal_mode = WAL;
        PRAGMA synchronous = NORMAL;
        PRAGMA foreign_keys = ON;
        PRAGMA temp_store = MEMORY;

        CREATE TABLE IF NOT EXISTS kv_settings (
            key TEXT PRIMARY KEY NOT NULL,
            value TEXT NOT NULL
        );

        CREATE TABLE IF NOT EXISTS businesses (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            email TEXT NOT NULL DEFAULT '',
            address TEXT NOT NULL DEFAULT '',
            state_code TEXT NOT NULL DEFAULT '',
            gstin TEXT NOT NULL DEFAULT '',
            tax_mode TEXT NOT NULL DEFAULT 'india_gst',
            currency_code TEXT NOT NULL DEFAULT 'INR',
            currency_symbol TEXT NOT NULL DEFAULT '₹',
            upi_id TEXT NOT NULL DEFAULT '',
            logo_path TEXT NOT NULL DEFAULT '',
            settings_json TEXT NOT NULL DEFAULT '{}',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS categories (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            parent_id TEXT,
            sort_order INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE IF NOT EXISTS products (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            category_id TEXT REFERENCES categories(id) ON DELETE SET NULL,
            name TEXT NOT NULL,
            sku TEXT NOT NULL DEFAULT '',
            barcode TEXT NOT NULL DEFAULT '',
            hsn_code TEXT NOT NULL DEFAULT '',
            unit TEXT NOT NULL DEFAULT 'pcs',
            pack_unit TEXT NOT NULL DEFAULT '',
            pack_size REAL NOT NULL DEFAULT 1.0,
            cost_price REAL NOT NULL DEFAULT 0.0,
            sell_price REAL NOT NULL DEFAULT 0.0,
            mrp REAL NOT NULL DEFAULT 0.0,
            tax_rate REAL NOT NULL DEFAULT 0.0,
            tax_inclusive INTEGER NOT NULL DEFAULT 1,
            cess_rate REAL NOT NULL DEFAULT 0.0,
            stock_qty REAL NOT NULL DEFAULT 0.0,
            low_stock_alert REAL NOT NULL DEFAULT 5.0,
            track_expiry INTEGER NOT NULL DEFAULT 0,
            variants_json TEXT NOT NULL DEFAULT '[]',
            extra_json TEXT NOT NULL DEFAULT '{}',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_products_biz ON products(business_id, is_active);
        CREATE INDEX IF NOT EXISTS idx_products_barcode ON products(business_id, barcode);
        CREATE INDEX IF NOT EXISTS idx_products_sku ON products(business_id, sku);

        CREATE VIRTUAL TABLE IF NOT EXISTS products_fts USING fts5(
            product_id UNINDEXED,
            business_id UNINDEXED,
            name,
            sku,
            barcode,
            hsn_code
        );

        CREATE TABLE IF NOT EXISTS price_tiers (
            id TEXT PRIMARY KEY NOT NULL,
            product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
            min_qty REAL NOT NULL,
            unit_price REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS stock_batches (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
            batch_no TEXT NOT NULL DEFAULT '',
            expiry_date TEXT NOT NULL DEFAULT '',
            qty REAL NOT NULL DEFAULT 0.0,
            cost_price REAL NOT NULL DEFAULT 0.0,
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS stock_movements (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            product_id TEXT NOT NULL REFERENCES products(id) ON DELETE CASCADE,
            movement_type TEXT NOT NULL,
            qty_delta REAL NOT NULL,
            ref_id TEXT NOT NULL DEFAULT '',
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_stock_mov_prod ON stock_movements(product_id, created_at DESC);

        CREATE TABLE IF NOT EXISTS parties (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            kind TEXT NOT NULL CHECK(kind IN ('customer', 'supplier')),
            name TEXT NOT NULL,
            phone TEXT NOT NULL DEFAULT '',
            email TEXT NOT NULL DEFAULT '',
            gstin TEXT NOT NULL DEFAULT '',
            state_code TEXT NOT NULL DEFAULT '',
            address TEXT NOT NULL DEFAULT '',
            credit_limit REAL NOT NULL DEFAULT 0.0,
            opening_balance REAL NOT NULL DEFAULT 0.0,
            balance REAL NOT NULL DEFAULT 0.0,
            loyalty_points INTEGER NOT NULL DEFAULT 0,
            notes TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_parties_biz ON parties(business_id, kind);

        CREATE TABLE IF NOT EXISTS accounts (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            kind TEXT NOT NULL CHECK(kind IN ('cash', 'bank', 'upi', 'loan')),
            balance REAL NOT NULL DEFAULT 0.0,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS invoices (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            doc_type TEXT NOT NULL DEFAULT 'invoice',
            bill_no TEXT NOT NULL,
            party_id TEXT REFERENCES parties(id) ON DELETE SET NULL,
            party_name TEXT NOT NULL DEFAULT 'Walk-in Customer',
            place_of_supply TEXT NOT NULL DEFAULT '',
            is_interstate INTEGER NOT NULL DEFAULT 0,
            subtotal REAL NOT NULL DEFAULT 0.0,
            discount_total REAL NOT NULL DEFAULT 0.0,
            tax_total REAL NOT NULL DEFAULT 0.0,
            round_off REAL NOT NULL DEFAULT 0.0,
            grand_total REAL NOT NULL DEFAULT 0.0,
            paid_amount REAL NOT NULL DEFAULT 0.0,
            due_amount REAL NOT NULL DEFAULT 0.0,
            status TEXT NOT NULL DEFAULT 'paid',
            tax_split_json TEXT NOT NULL DEFAULT '{}',
            notes TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL
        );

        CREATE INDEX IF NOT EXISTS idx_invoices_biz ON invoices(business_id, created_at DESC);
        CREATE INDEX IF NOT EXISTS idx_invoices_bill_no ON invoices(business_id, bill_no);

        CREATE TABLE IF NOT EXISTS invoice_items (
            id TEXT PRIMARY KEY NOT NULL,
            invoice_id TEXT NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
            product_id TEXT REFERENCES products(id) ON DELETE SET NULL,
            name TEXT NOT NULL,
            hsn_code TEXT NOT NULL DEFAULT '',
            unit TEXT NOT NULL DEFAULT 'pcs',
            qty REAL NOT NULL,
            unit_price REAL NOT NULL,
            discount_amount REAL NOT NULL DEFAULT 0.0,
            tax_rate REAL NOT NULL DEFAULT 0.0,
            cgst_amount REAL NOT NULL DEFAULT 0.0,
            sgst_amount REAL NOT NULL DEFAULT 0.0,
            igst_amount REAL NOT NULL DEFAULT 0.0,
            cess_amount REAL NOT NULL DEFAULT 0.0,
            line_total REAL NOT NULL
        );

        CREATE TABLE IF NOT EXISTS payments (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            direction TEXT NOT NULL CHECK(direction IN ('in', 'out')),
            party_id TEXT REFERENCES parties(id) ON DELETE SET NULL,
            invoice_id TEXT REFERENCES invoices(id) ON DELETE SET NULL,
            account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL,
            mode TEXT NOT NULL,
            amount REAL NOT NULL,
            ref_no TEXT NOT NULL DEFAULT '',
            note TEXT NOT NULL DEFAULT '',
            status TEXT NOT NULL DEFAULT 'cleared',
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS expenses (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            category TEXT NOT NULL,
            amount REAL NOT NULL,
            account_id TEXT REFERENCES accounts(id) ON DELETE SET NULL,
            note TEXT NOT NULL DEFAULT '',
            expense_date INTEGER NOT NULL,
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS day_closings (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            closing_date TEXT NOT NULL,
            opening_cash REAL NOT NULL,
            cash_sales REAL NOT NULL,
            cash_in REAL NOT NULL,
            cash_out REAL NOT NULL,
            expected_cash REAL NOT NULL,
            counted_cash REAL NOT NULL,
            difference REAL NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS offers (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            title TEXT NOT NULL,
            kind TEXT NOT NULL,
            rules_json TEXT NOT NULL,
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS print_templates (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            kind TEXT NOT NULL,
            design_json TEXT NOT NULL,
            updated_at INTEGER NOT NULL
        );

        CREATE TABLE IF NOT EXISTS staff_pins (
            id TEXT PRIMARY KEY NOT NULL,
            business_id TEXT NOT NULL REFERENCES businesses(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            role TEXT NOT NULL DEFAULT 'cashier',
            pin_hash TEXT NOT NULL,
            permissions_json TEXT NOT NULL DEFAULT '{}',
            is_active INTEGER NOT NULL DEFAULT 1,
            created_at INTEGER NOT NULL
        );
        "#,
    )?;

    conn.execute(
        "INSERT OR REPLACE INTO kv_settings (key, value) VALUES ('schema_version', ?1)",
        [SCHEMA_VERSION.to_string()],
    )?;
    Ok(())
}
