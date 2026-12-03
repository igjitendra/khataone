use crate::db::models::*;
use crate::db::schema::init_schema;
use crate::error::{KhataError, Result};
use crate::pos::compute_cart;
use crate::tax::TaxMode;
use chrono::Utc;
use rusqlite::{params, Connection, OptionalExtension};
use std::path::Path;
use uuid::Uuid;

pub struct KhataStore {
    conn: Connection,
}

impl KhataStore {
    /// Opens or creates the local offline SQLite database and bootstraps a default business if empty (Zero-Login).
    pub fn open<P: AsRef<Path>>(db_path: P) -> Result<Self> {
        let conn = Connection::open(db_path)?;
        init_schema(&conn)?;
        let store = Self { conn };
        store.ensure_default_workspace()?;
        Ok(store)
    }

    pub fn open_in_memory() -> Result<Self> {
        let conn = Connection::open_in_memory()?;
        init_schema(&conn)?;
        let store = Self { conn };
        store.ensure_default_workspace()?;
        Ok(store)
    }

    pub fn conn(&self) -> &Connection {
        &self.conn
    }

    fn now_ms() -> i64 {
        Utc::now().timestamp_millis()
    }

    /// Ensures at least one local business & default Cash Drawer account exist on first launch without any login.
    fn ensure_default_workspace(&self) -> Result<()> {
        let count: i64 = self
            .conn
            .query_row("SELECT COUNT(*) FROM businesses", [], |r| r.get(0))?;
        if count > 0 {
            return Ok(());
        }
        let now = Self::now_ms();
        let biz_id = Uuid::new_v4().to_string();
        self.conn.execute(
            "INSERT INTO businesses (id, name, tax_mode, currency_code, currency_symbol, created_at, updated_at)
             VALUES (?1, 'My Shop', 'india_gst', 'INR', '₹', ?2, ?2)",
            params![biz_id, now],
        )?;
        let cash_id = Uuid::new_v4().to_string();
        self.conn.execute(
            "INSERT INTO accounts (id, business_id, name, kind, balance, is_default, created_at)
             VALUES (?1, ?2, 'Cash Drawer', 'cash', 0.0, 1, ?3)",
            params![cash_id, biz_id, now],
        )?;
        self.conn.execute(
            "INSERT OR REPLACE INTO kv_settings (key, value) VALUES ('active_business_id', ?1)",
            [&biz_id],
        )?;
        Ok(())
    }

    pub fn get_active_business(&self) -> Result<Business> {
        let active_id: Option<String> = self
            .conn
            .query_row(
                "SELECT value FROM kv_settings WHERE key = 'active_business_id'",
                [],
                |r| r.get(0),
            )
            .optional()?;

        let query = if active_id.is_some() {
            "SELECT id, name, phone, email, address, state_code, gstin, tax_mode, currency_code, currency_symbol, upi_id, logo_path, settings_json, created_at, updated_at FROM businesses WHERE id = ?1"
        } else {
            "SELECT id, name, phone, email, address, state_code, gstin, tax_mode, currency_code, currency_symbol, upi_id, logo_path, settings_json, created_at, updated_at FROM businesses LIMIT 1"
        };

        let row_mapper = |r: &rusqlite::Row| {
            Ok(Business {
                id: r.get(0)?,
                name: r.get(1)?,
                phone: r.get(2)?,
                email: r.get(3)?,
                address: r.get(4)?,
                state_code: r.get(5)?,
                gstin: r.get(6)?,
                tax_mode: r.get(7)?,
                currency_code: r.get(8)?,
                currency_symbol: r.get(9)?,
                upi_id: r.get(10)?,
                logo_path: r.get(11)?,
                settings_json: r.get(12)?,
                created_at: r.get(13)?,
                updated_at: r.get(14)?,
            })
        };

        let biz = if let Some(id) = active_id {
            self.conn.query_row(query, [id], row_mapper)?
        } else {
            self.conn.query_row(query, [], row_mapper)?
        };
        Ok(biz)
    }

    pub fn update_business(&self, biz: &Business) -> Result<()> {
        let now = Self::now_ms();
        self.conn.execute(
            "UPDATE businesses SET name=?1, phone=?2, email=?3, address=?4, state_code=?5, gstin=?6,
             tax_mode=?7, currency_code=?8, currency_symbol=?9, upi_id=?10, logo_path=?11,
             settings_json=?12, updated_at=?13 WHERE id=?14",
            params![
                biz.name,
                biz.phone,
                biz.email,
                biz.address,
                biz.state_code,
                biz.gstin,
                biz.tax_mode,
                biz.currency_code,
                biz.currency_symbol,
                biz.upi_id,
                biz.logo_path,
                biz.settings_json,
                now,
                biz.id
            ],
        )?;
        Ok(())
    }

    pub fn upsert_product(&self, p: &Product) -> Result<String> {
        let now = Self::now_ms();
        let id = if p.id.is_empty() {
            Uuid::new_v4().to_string()
        } else {
            p.id.clone()
        };
        self.conn.execute(
            "INSERT INTO products (
                id, business_id, category_id, name, sku, barcode, hsn_code, unit, pack_unit, pack_size,
                cost_price, sell_price, mrp, tax_rate, tax_inclusive, cess_rate, stock_qty,
                low_stock_alert, track_expiry, variants_json, extra_json, is_active, created_at, updated_at
             ) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12,?13,?14,?15,?16,?17,?18,?19,?20,?21,?22,?23,?24)
             ON CONFLICT(id) DO UPDATE SET
                category_id=excluded.category_id, name=excluded.name, sku=excluded.sku,
                barcode=excluded.barcode, hsn_code=excluded.hsn_code, unit=excluded.unit,
                pack_unit=excluded.pack_unit, pack_size=excluded.pack_size,
                cost_price=excluded.cost_price, sell_price=excluded.sell_price, mrp=excluded.mrp,
                tax_rate=excluded.tax_rate, tax_inclusive=excluded.tax_inclusive, cess_rate=excluded.cess_rate,
                stock_qty=excluded.stock_qty, low_stock_alert=excluded.low_stock_alert,
                track_expiry=excluded.track_expiry, variants_json=excluded.variants_json,
                extra_json=excluded.extra_json, is_active=excluded.is_active, updated_at=excluded.updated_at",
            params![
                id, p.business_id, p.category_id, p.name, p.sku, p.barcode, p.hsn_code, p.unit,
                p.pack_unit, p.pack_size, p.cost_price, p.sell_price, p.mrp, p.tax_rate,
                p.tax_inclusive as i32, p.cess_rate, p.stock_qty, p.low_stock_alert,
                p.track_expiry as i32, p.variants_json, p.extra_json, p.is_active as i32,
                if p.created_at == 0 { now } else { p.created_at }, now
            ],
        )?;
        self.conn.execute("DELETE FROM products_fts WHERE product_id = ?1", [&id])?;
        self.conn.execute(
            "INSERT INTO products_fts (product_id, business_id, name, sku, barcode, hsn_code) VALUES (?1,?2,?3,?4,?5,?6)",
            params![id, p.business_id, p.name, p.sku, p.barcode, p.hsn_code],
        )?;
        Ok(id)
    }

    pub fn search_products(&self, business_id: &str, query: &str, limit: i64) -> Result<Vec<Product>> {
        let q = query.trim();
        let sql = if q.is_empty() {
            "SELECT id, business_id, category_id, name, sku, barcode, hsn_code, unit, pack_unit, pack_size,
             cost_price, sell_price, mrp, tax_rate, tax_inclusive, cess_rate, stock_qty, low_stock_alert,
             track_expiry, variants_json, extra_json, is_active, created_at, updated_at
             FROM products WHERE business_id = ?1 AND is_active = 1 ORDER BY name ASC LIMIT ?2"
        } else {
            "SELECT p.id, p.business_id, p.category_id, p.name, p.sku, p.barcode, p.hsn_code, p.unit, p.pack_unit, p.pack_size,
             p.cost_price, p.sell_price, p.mrp, p.tax_rate, p.tax_inclusive, p.cess_rate, p.stock_qty, p.low_stock_alert,
             p.track_expiry, p.variants_json, p.extra_json, p.is_active, p.created_at, p.updated_at
             FROM products p
             WHERE p.business_id = ?1 AND p.is_active = 1
               AND (p.barcode = ?2 OR p.sku = ?2 OR p.name LIKE '%' || ?2 || '%')
             ORDER BY p.name ASC LIMIT ?3"
        };

        let map_row = |r: &rusqlite::Row| {
            Ok(Product {
                id: r.get(0)?,
                business_id: r.get(1)?,
                category_id: r.get(2)?,
                name: r.get(3)?,
                sku: r.get(4)?,
                barcode: r.get(5)?,
                hsn_code: r.get(6)?,
                unit: r.get(7)?,
                pack_unit: r.get(8)?,
                pack_size: r.get(9)?,
                cost_price: r.get(10)?,
                sell_price: r.get(11)?,
                mrp: r.get(12)?,
                tax_rate: r.get(13)?,
                tax_inclusive: r.get::<_, i32>(14)? != 0,
                cess_rate: r.get(15)?,
                stock_qty: r.get(16)?,
                low_stock_alert: r.get(17)?,
                track_expiry: r.get::<_, i32>(18)? != 0,
                variants_json: r.get(19)?,
                extra_json: r.get(20)?,
                is_active: r.get::<_, i32>(21)? != 0,
                created_at: r.get(22)?,
                updated_at: r.get(23)?,
            })
        };

        let mut stmt = self.conn.prepare(sql)?;
        let rows = if q.is_empty() {
            stmt.query_map(params![business_id, limit], map_row)?
        } else {
            stmt.query_map(params![business_id, q, limit], map_row)?
        };
        let mut out = Vec::new();
        for r in rows {
            out.push(r?);
        }
        Ok(out)
    }

    pub fn upsert_party(&self, p: &Party) -> Result<String> {
        let now = Self::now_ms();
        let id = if p.id.is_empty() {
            Uuid::new_v4().to_string()
        } else {
            p.id.clone()
        };
        self.conn.execute(
            "INSERT INTO parties (
                id, business_id, kind, name, phone, email, gstin, state_code, address,
                credit_limit, opening_balance, balance, loyalty_points, notes, created_at, updated_at
             ) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12,?13,?14,?15,?16)
             ON CONFLICT(id) DO UPDATE SET
                name=excluded.name, phone=excluded.phone, email=excluded.email,
                gstin=excluded.gstin, state_code=excluded.state_code, address=excluded.address,
                credit_limit=excluded.credit_limit, notes=excluded.notes, updated_at=excluded.updated_at",
            params![
                id, p.business_id, p.kind, p.name, p.phone, p.email, p.gstin, p.state_code, p.address,
                p.credit_limit, p.opening_balance, p.balance, p.loyalty_points, p.notes,
                if p.created_at == 0 { now } else { p.created_at }, now
            ],
        )?;
        Ok(id)
    }

    /// Creates an invoice atomically: computes taxes, saves lines, deducts stock, logs stock movement,
    /// updates party due balance, and records split payments into cash/bank accounts.
    pub fn create_invoice(&mut self, req: &CreateInvoiceRequest) -> Result<InvoiceSummary> {
        if req.lines.is_empty() {
            return Err(KhataError::Validation("Invoice must have at least one item".into()));
        }
        let biz = self.get_active_business()?;
        let mode = TaxMode::from_str(&biz.tax_mode);
        let cart = compute_cart(&req.lines, req.bill_discount, req.is_interstate, mode, &req.payments);
        let now = Self::now_ms();
        let inv_id = Uuid::new_v4().to_string();

        let tx = self.conn.transaction()?;
        let bill_seq: i64 = tx.query_row(
            "SELECT COUNT(*) + 1 FROM invoices WHERE business_id = ?1 AND doc_type = ?2",
            params![req.business_id, req.doc_type],
            |r| r.get(0),
        )?;
        let prefix = match req.doc_type.as_str() {
            "estimate" => "EST",
            "challan" => "DC",
            "credit_note" => "CN",
            _ => "INV",
        };
        let bill_no = format!("{prefix}-{bill_seq:04}");

        tx.execute(
            "INSERT INTO invoices (
                id, business_id, doc_type, bill_no, party_id, party_name, place_of_supply,
                is_interstate, subtotal, discount_total, tax_total, round_off, grand_total,
                paid_amount, due_amount, status, notes, created_at, updated_at
             ) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12,?13,?14,?15,?16,?17,?18,?18)",
            params![
                inv_id, req.business_id, req.doc_type, bill_no, req.party_id, req.party_name,
                req.place_of_supply, req.is_interstate as i32, cart.subtotal, cart.discount_total,
                cart.tax_total, cart.round_off, cart.grand_total, cart.paid_amount, cart.due_amount,
                cart.status, req.notes, now
            ],
        )?;

        let deducts_stock = req.doc_type == "invoice" || req.doc_type == "challan";
        for (idx, line) in req.lines.iter().enumerate() {
            let tax_res = &cart.lines[idx];
            let line_id = Uuid::new_v4().to_string();
            tx.execute(
                "INSERT INTO invoice_items (
                    id, invoice_id, product_id, name, hsn_code, unit, qty, unit_price,
                    discount_amount, tax_rate, cgst_amount, sgst_amount, igst_amount, cess_amount, line_total
                 ) VALUES (?1,?2,?3,?4,?5,?6,?7,?8,?9,?10,?11,?12,?13,?14,?15)",
                params![
                    line_id, inv_id, line.product_id, line.name, line.hsn_code, line.unit, line.qty,
                    line.unit_price, line.discount_amount, line.tax_rate, tax_res.cgst, tax_res.sgst,
                    tax_res.igst, tax_res.cess, tax_res.line_total
                ],
            )?;
            if deducts_stock {
                if let Some(pid) = &line.product_id {
                    tx.execute(
                        "UPDATE products SET stock_qty = stock_qty - ?1, updated_at = ?2 WHERE id = ?3",
                        params![line.qty, now, pid],
                    )?;
                    let mov_id = Uuid::new_v4().to_string();
                    tx.execute(
                        "INSERT INTO stock_movements (id, business_id, product_id, movement_type, qty_delta, ref_id, note, created_at)
                         VALUES (?1, ?2, ?3, 'sale', ?4, ?5, ?6, ?7)",
                        params![mov_id, req.business_id, pid, -line.qty, inv_id, bill_no, now],
                    )?;
                }
            }
        }

        if req.doc_type == "invoice" && cart.due_amount > 0.0 {
            if let Some(party_id) = &req.party_id {
                tx.execute(
                    "UPDATE parties SET balance = balance + ?1, updated_at = ?2 WHERE id = ?3",
                    params![cart.due_amount, now, party_id],
                )?;
            }
        }

        for pay in &req.payments {
            if pay.amount <= 0.0 {
                continue;
            }
            let pay_id = Uuid::new_v4().to_string();
            tx.execute(
                "INSERT INTO payments (id, business_id, direction, party_id, invoice_id, account_id, mode, amount, ref_no, created_at)
                 VALUES (?1, ?2, 'in', ?3, ?4, ?5, ?6, ?7, ?8, ?9)",
                params![pay_id, req.business_id, req.party_id, inv_id, pay.account_id, pay.mode, pay.amount, pay.ref_no, now],
            )?;
            if let Some(acc_id) = &pay.account_id {
                tx.execute(
                    "UPDATE accounts SET balance = balance + ?1 WHERE id = ?2",
                    params![pay.amount, acc_id],
                )?;
            }
        }

        tx.commit()?;

        Ok(InvoiceSummary {
            id: inv_id,
            bill_no,
            doc_type: req.doc_type.clone(),
            party_name: req.party_name.clone(),
            subtotal: cart.subtotal,
            discount_total: cart.discount_total,
            tax_total: cart.tax_total,
            round_off: cart.round_off,
            grand_total: cart.grand_total,
            paid_amount: cart.paid_amount,
            due_amount: cart.due_amount,
            status: cart.status,
            created_at: now,
        })
    }

    pub fn get_dashboard_metrics(&self, business_id: &str) -> Result<DashboardMetrics> {
        let day_start = Utc::now()
            .date_naive()
            .and_hms_opt(0, 0, 0)
            .map(|dt| dt.and_utc().timestamp_millis())
            .unwrap_or(0);

        let (today_sales, today_bills): (f64, i64) = self.conn.query_row(
            "SELECT COALESCE(SUM(grand_total), 0.0), COUNT(*) FROM invoices
             WHERE business_id = ?1 AND doc_type = 'invoice' AND created_at >= ?2",
            params![business_id, day_start],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;

        let total_receivable: f64 = self.conn.query_row(
            "SELECT COALESCE(SUM(balance), 0.0) FROM parties WHERE business_id = ?1 AND kind = 'customer' AND balance > 0",
            [business_id],
            |r| r.get(0),
        )?;

        let total_payable: f64 = self.conn.query_row(
            "SELECT COALESCE(SUM(balance), 0.0) FROM parties WHERE business_id = ?1 AND kind = 'supplier' AND balance > 0",
            [business_id],
            |r| r.get(0),
        )?;

        let (total_products, low_stock_count): (i64, i64) = self.conn.query_row(
            "SELECT COUNT(*), COALESCE(SUM(CASE WHEN stock_qty <= low_stock_alert THEN 1 ELSE 0 END), 0)
             FROM products WHERE business_id = ?1 AND is_active = 1",
            [business_id],
            |r| Ok((r.get(0)?, r.get(1)?)),
        )?;

        let cash_balance: f64 = self.conn.query_row(
            "SELECT COALESCE(SUM(balance), 0.0) FROM accounts WHERE business_id = ?1 AND kind = 'cash'",
            [business_id],
            |r| r.get(0),
        )?;

        Ok(DashboardMetrics {
            today_sales,
            today_bills,
            total_receivable,
            total_payable,
            low_stock_count,
            total_products,
            cash_balance,
        })
    }
}
