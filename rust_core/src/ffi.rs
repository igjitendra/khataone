use crate::backup;
use crate::db::models::*;
use crate::db::repository::KhataStore;
use crate::hash_local_pin;
use crate::pos::{build_upi_qr_uri, compute_cart};
use crate::print_engine::{build_escpos_receipt, build_tspl_label};
use crate::tax::{generate_zatca_tlv_qr, validate_gstin, TaxMode};
use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use std::ffi::{CStr, CString};
use std::os::raw::c_char;
use std::path::Path;

fn to_c_string(s: String) -> *mut c_char {
    CString::new(s)
        .unwrap_or_else(|_| CString::new("{\"error\":\"null byte\"}").unwrap())
        .into_raw()
}

fn ok_json<T: serde::Serialize>(val: &T) -> *mut c_char {
    match serde_json::to_string(val) {
        Ok(s) => to_c_string(format!("{{\"ok\":true,\"data\":{s}}}")),
        Err(e) => err_json(&e.to_string()),
    }
}

fn err_json(msg: &str) -> *mut c_char {
    let escaped = serde_json::to_string(msg).unwrap_or_else(|_| "\"unknown error\"".into());
    to_c_string(format!("{{\"ok\":false,\"error\":{escaped}}}"))
}

unsafe fn read_c_str<'a>(ptr: *const c_char) -> Option<&'a str> {
    if ptr.is_null() {
        None
    } else {
        CStr::from_ptr(ptr).to_str().ok()
    }
}

/// Frees a C string allocated by `khataone_*` FFI functions.
#[no_mangle]
pub unsafe extern "C" fn khataone_free_string(ptr: *mut c_char) {
    if !ptr.is_null() {
        drop(CString::from_raw(ptr));
    }
}

/// Opens (or initializes) a local SQLite database at `db_path` and returns an opaque handle.
#[no_mangle]
pub unsafe extern "C" fn khataone_open_db(db_path: *const c_char) -> *mut KhataStore {
    let Some(path) = read_c_str(db_path) else {
        return std::ptr::null_mut();
    };
    match KhataStore::open(path) {
        Ok(store) => Box::into_raw(Box::new(store)),
        Err(_) => std::ptr::null_mut(),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_close_db(handle: *mut KhataStore) {
    if !handle.is_null() {
        drop(Box::from_raw(handle));
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_get_active_business(handle: *mut KhataStore) -> *mut c_char {
    let Some(store) = handle.as_ref() else {
        return err_json("Invalid store handle");
    };
    match store.get_active_business() {
        Ok(biz) => ok_json(&biz),
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_update_business(
    handle: *mut KhataStore,
    business_json: *const c_char,
) -> *mut c_char {
    let (Some(store), Some(json)) = (handle.as_ref(), read_c_str(business_json)) else {
        return err_json("Invalid arguments");
    };
    match serde_json::from_str::<Business>(json) {
        Ok(biz) => match store.update_business(&biz) {
            Ok(()) => ok_json(&true),
            Err(e) => err_json(&e.to_string()),
        },
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_search_products(
    handle: *mut KhataStore,
    business_id: *const c_char,
    query: *const c_char,
    limit: i64,
) -> *mut c_char {
    let (Some(store), Some(biz_id), Some(q)) =
        (handle.as_ref(), read_c_str(business_id), read_c_str(query))
    else {
        return err_json("Invalid arguments");
    };
    match store.search_products(biz_id, q, limit) {
        Ok(list) => ok_json(&list),
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_upsert_product(
    handle: *mut KhataStore,
    product_json: *const c_char,
) -> *mut c_char {
    let (Some(store), Some(json)) = (handle.as_ref(), read_c_str(product_json)) else {
        return err_json("Invalid arguments");
    };
    match serde_json::from_str::<Product>(json) {
        Ok(prod) => match store.upsert_product(&prod) {
            Ok(id) => ok_json(&id),
            Err(e) => err_json(&e.to_string()),
        },
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_create_invoice(
    handle: *mut KhataStore,
    request_json: *const c_char,
) -> *mut c_char {
    let (Some(store), Some(json)) = (handle.as_mut(), read_c_str(request_json)) else {
        return err_json("Invalid arguments");
    };
    match serde_json::from_str::<CreateInvoiceRequest>(json) {
        Ok(req) => match store.create_invoice(&req) {
            Ok(summary) => ok_json(&summary),
            Err(e) => err_json(&e.to_string()),
        },
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_dashboard_metrics(
    handle: *mut KhataStore,
    business_id: *const c_char,
) -> *mut c_char {
    let (Some(store), Some(biz_id)) = (handle.as_ref(), read_c_str(business_id)) else {
        return err_json("Invalid arguments");
    };
    match store.get_dashboard_metrics(biz_id) {
        Ok(m) => ok_json(&m),
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_validate_gstin(gstin: *const c_char) -> i32 {
    match read_c_str(gstin) {
        Some(g) => i32::from(validate_gstin(g)),
        None => 0,
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_build_upi_qr(
    upi_id: *const c_char,
    payee_name: *const c_char,
    amount: f64,
    bill_no: *const c_char,
) -> *mut c_char {
    let (Some(upi), Some(name), Some(bill)) =
        (read_c_str(upi_id), read_c_str(payee_name), read_c_str(bill_no))
    else {
        return err_json("Invalid arguments");
    };
    ok_json(&build_upi_qr_uri(upi, name, amount, bill))
}

#[no_mangle]
pub unsafe extern "C" fn khataone_build_zatca_qr(
    seller: *const c_char,
    vat_no: *const c_char,
    iso_ts: *const c_char,
    total: f64,
    vat_total: f64,
) -> *mut c_char {
    let (Some(s), Some(v), Some(ts)) =
        (read_c_str(seller), read_c_str(vat_no), read_c_str(iso_ts))
    else {
        return err_json("Invalid arguments");
    };
    ok_json(&generate_zatca_tlv_qr(s, v, ts, total, vat_total))
}

#[no_mangle]
pub unsafe extern "C" fn khataone_build_tspl_label(
    shop: *const c_char,
    item: *const c_char,
    barcode: *const c_char,
    price_text: *const c_char,
    width_mm: u32,
    height_mm: u32,
    copies: u32,
) -> *mut c_char {
    let (Some(s), Some(i), Some(b), Some(p)) = (
        read_c_str(shop),
        read_c_str(item),
        read_c_str(barcode),
        read_c_str(price_text),
    ) else {
        return err_json("Invalid arguments");
    };
    ok_json(&build_tspl_label(s, i, b, p, width_mm, height_mm, copies))
}

/// Builds Base64-encoded ESC/POS thermal receipt bytes from JSON payload `{business, bill_no, party_name, lines, bill_discount, is_interstate, cols, kick_drawer}`.
#[no_mangle]
pub unsafe extern "C" fn khataone_build_escpos_receipt(payload_json: *const c_char) -> *mut c_char {
    #[derive(serde::Deserialize)]
    struct ReceiptInput {
        business: Business,
        bill_no: String,
        party_name: String,
        lines: Vec<CreateInvoiceLine>,
        bill_discount: f64,
        is_interstate: bool,
        cols: usize,
        kick_drawer: bool,
    }

    let Some(json) = read_c_str(payload_json) else {
        return err_json("Invalid arguments");
    };
    let parsed: ReceiptInput = match serde_json::from_str(json) {
        Ok(p) => p,
        Err(e) => return err_json(&e.to_string()),
    };
    let mode = TaxMode::from_str(&parsed.business.tax_mode);
    let cart = compute_cart(
        &parsed.lines,
        parsed.bill_discount,
        parsed.is_interstate,
        mode,
        &[],
    );
    let bytes = build_escpos_receipt(
        &parsed.business,
        &parsed.bill_no,
        &parsed.party_name,
        &parsed.lines,
        &cart,
        parsed.cols,
        parsed.kick_drawer,
    );
    ok_json(&B64.encode(bytes))
}

#[no_mangle]
pub unsafe extern "C" fn khataone_export_zstd_backup(
    db_path: *const c_char,
    out_path: *const c_char,
) -> *mut c_char {
    let (Some(db), Some(out)) = (read_c_str(db_path), read_c_str(out_path)) else {
        return err_json("Invalid arguments");
    };
    match backup::export_zstd_backup(Path::new(db), Path::new(out)) {
        Ok(bytes) => ok_json(&bytes),
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_restore_zstd_backup(
    backup_path: *const c_char,
    target_db_path: *const c_char,
) -> *mut c_char {
    let (Some(bk), Some(db)) = (read_c_str(backup_path), read_c_str(target_db_path)) else {
        return err_json("Invalid arguments");
    };
    match backup::restore_zstd_backup(Path::new(bk), Path::new(db)) {
        Ok(bytes) => ok_json(&bytes),
        Err(e) => err_json(&e.to_string()),
    }
}

#[no_mangle]
pub unsafe extern "C" fn khataone_hash_pin(pin: *const c_char) -> *mut c_char {
    let Some(raw) = read_c_str(pin) else {
        return err_json("Invalid PIN");
    };
    ok_json(&hash_local_pin(raw))
}
