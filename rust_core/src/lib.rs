pub mod backup;
pub mod db;
pub mod error;
pub mod ffi;
pub mod pos;
pub mod print_engine;
pub mod tax;

use sha2::{Digest, Sha256};

/// Hashes an optional local counter PIN consistently with the Dart layer (`khataone:<pin>`).
pub fn hash_local_pin(pin: &str) -> String {
    let mut hasher = Sha256::new();
    hasher.update(format!("khataone:{}", pin.trim()).as_bytes());
    hex::encode(hasher.finalize())
}

#[cfg(test)]
mod tests {
    use super::hash_local_pin;
    use crate::db::models::*;
    use crate::db::repository::KhataStore;
    use crate::pos::{build_upi_qr_uri, compute_cart, resolve_tier_price};
    use crate::print_engine::{build_escpos_receipt, build_tspl_label};
    use crate::tax::TaxMode;

    #[test]
    fn test_zero_login_workspace_and_invoice_flow() {
        let mut store = KhataStore::open_in_memory().expect("open db");
        let biz = store.get_active_business().expect("default biz");
        assert_eq!(biz.name, "My Shop");

        let prod_id = store
            .upsert_product(&Product {
                id: String::new(),
                business_id: biz.id.clone(),
                category_id: None,
                name: "Masala Chai 250g".into(),
                sku: "TEA-250".into(),
                barcode: "8901234567890".into(),
                hsn_code: "0902".into(),
                unit: "pcs".into(),
                pack_unit: "box".into(),
                pack_size: 12.0,
                cost_price: 80.0,
                sell_price: 118.0,
                mrp: 125.0,
                tax_rate: 18.0,
                tax_inclusive: true,
                cess_rate: 0.0,
                stock_qty: 20.0,
                low_stock_alert: 5.0,
                track_expiry: false,
                variants_json: "[]".into(),
                extra_json: "{}".into(),
                is_active: true,
                created_at: 0,
                updated_at: 0,
            })
            .expect("insert product");

        let inv = store
            .create_invoice(&CreateInvoiceRequest {
                business_id: biz.id.clone(),
                doc_type: "invoice".into(),
                party_id: None,
                party_name: "Walk-in Customer".into(),
                place_of_supply: "MH".into(),
                is_interstate: false,
                bill_discount: 0.0,
                notes: String::new(),
                lines: vec![CreateInvoiceLine {
                    product_id: Some(prod_id),
                    name: "Masala Chai 250g".into(),
                    hsn_code: "0902".into(),
                    unit: "pcs".into(),
                    qty: 2.0,
                    unit_price: 118.0,
                    discount_amount: 0.0,
                    tax_rate: 18.0,
                    tax_inclusive: true,
                    cess_rate: 0.0,
                }],
                payments: vec![PaymentSplit {
                    mode: "cash".into(),
                    amount: 236.0,
                    account_id: None,
                    ref_no: String::new(),
                }],
            })
            .expect("create invoice");

        assert_eq!(inv.bill_no, "INV-0001");
        assert_eq!(inv.grand_total, 236.0);
        assert_eq!(inv.status, "paid");

        let found = store.search_products(&biz.id, "8901234567890", 10).unwrap();
        assert_eq!(found.len(), 1);
        assert_eq!(found[0].stock_qty, 18.0);
    }

    #[test]
    fn test_pin_hash_pos_tiers_and_print() {
        assert_eq!(hash_local_pin("1234").len(), 64);
        assert_eq!(resolve_tier_price(100.0, 12.0, &[(5.0, 90.0), (10.0, 80.0)]), 80.0);

        let uri = build_upi_qr_uri("shop@upi", "My Shop", 250.5, "INV-0001");
        assert!(uri.starts_with("upi://pay?pa=shop@upi"));

        let biz = Business {
            id: "b1".into(),
            name: "KhataOne Test".into(),
            phone: "9999999999".into(),
            email: String::new(),
            address: "Pune".into(),
            state_code: "27".into(),
            gstin: "27AAPFU0939F1ZV".into(),
            tax_mode: "india_gst".into(),
            currency_code: "INR".into(),
            currency_symbol: "₹".into(),
            upi_id: "shop@upi".into(),
            logo_path: String::new(),
            settings_json: "{}".into(),
            created_at: 0,
            updated_at: 0,
        };
        let line = CreateInvoiceLine {
            product_id: None,
            name: "Item A".into(),
            hsn_code: "1001".into(),
            unit: "pcs".into(),
            qty: 1.0,
            unit_price: 100.0,
            discount_amount: 0.0,
            tax_rate: 5.0,
            tax_inclusive: true,
            cess_rate: 0.0,
        };
        let cart = compute_cart(&[line.clone()], 0.0, false, TaxMode::IndiaGst, &[]);
        let escpos = build_escpos_receipt(&biz, "INV-0001", "Walk-in", &[line], &cart, 48, true);
        assert!(escpos.starts_with(&[0x1B, 0x40]));

        let tspl = build_tspl_label("KhataOne", "Item A", "8901001", "Rs 100", 50, 30, 2);
        assert!(tspl.contains("PRINT 2,1"));

        let tmp_dir = std::env::temp_dir();
        let src_db = tmp_dir.join("khataone_test_src.db");
        let bk_file = tmp_dir.join("khataone_test.khataone");
        let dst_db = tmp_dir.join("khataone_test_dst.db");
        let _ = std::fs::remove_file(&src_db);
        let _ = std::fs::remove_file(&bk_file);
        let _ = std::fs::remove_file(&dst_db);

        {
            let _st = KhataStore::open(&src_db).unwrap();
        }
        let zstd_sz = crate::backup::export_zstd_backup(&src_db, &bk_file).unwrap();
        assert!(zstd_sz > 0);
        let restored_sz = crate::backup::restore_zstd_backup(&bk_file, &dst_db).unwrap();
        assert!(restored_sz > 0);
        let _ = std::fs::remove_file(&src_db);
        let _ = std::fs::remove_file(&bk_file);
        let _ = std::fs::remove_file(&dst_db);
    }
}
