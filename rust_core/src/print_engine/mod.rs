use crate::db::models::{Business, CreateInvoiceLine};
use crate::pos::ComputedCart;

fn push_row(out: &mut Vec<u8>, width: usize, symbol: &str, label: &str, val: f64) {
    let right = format!("{symbol}{val:.2}");
    let pad = width.saturating_sub(label.len() + right.len()).max(1);
    out.extend_from_slice(format!("{label}{}{right}\n", " ".repeat(pad)).as_bytes());
}

/// Generates raw ESC/POS bytes for 58mm (32 cols) or 80mm (48 cols) thermal receipt printers.
pub fn build_escpos_receipt(
    biz: &Business,
    bill_no: &str,
    party_name: &str,
    lines: &[CreateInvoiceLine],
    cart: &ComputedCart,
    cols: usize,
    kick_drawer: bool,
) -> Vec<u8> {
    let width = if cols >= 42 { 48 } else { 32 };
    let sep = "-".repeat(width);
    let mut out: Vec<u8> = Vec::with_capacity(1024);

    // ESC @ (initialize)
    out.extend_from_slice(&[0x1B, 0x40]);
    // Center align + Bold
    out.extend_from_slice(&[0x1B, 0x61, 0x01, 0x1B, 0x45, 0x01]);
    out.extend_from_slice(format!("{}\n", biz.name).as_bytes());
    out.extend_from_slice(&[0x1B, 0x45, 0x00]);
    if !biz.address.is_empty() {
        out.extend_from_slice(format!("{}\n", biz.address).as_bytes());
    }
    if !biz.phone.is_empty() {
        out.extend_from_slice(format!("Ph: {}\n", biz.phone).as_bytes());
    }
    if !biz.gstin.is_empty() {
        out.extend_from_slice(format!("GSTIN: {}\n", biz.gstin).as_bytes());
    }

    // Left align
    out.extend_from_slice(&[0x1B, 0x61, 0x00]);
    out.extend_from_slice(format!("{sep}\n").as_bytes());
    out.extend_from_slice(format!("Bill: {bill_no}  Party: {party_name}\n").as_bytes());
    out.extend_from_slice(format!("{sep}\n").as_bytes());

    for l in lines {
        let amt = l.qty * l.unit_price - l.discount_amount;
        out.extend_from_slice(format!("{}\n", l.name).as_bytes());
        let left = format!("  {:.2} {} x {:.2}", l.qty, l.unit, l.unit_price);
        let right = format!("{}{:.2}", biz.currency_symbol, amt);
        let pad = width.saturating_sub(left.len() + right.len()).max(1);
        out.extend_from_slice(format!("{left}{}{right}\n", " ".repeat(pad)).as_bytes());
    }

    out.extend_from_slice(format!("{sep}\n").as_bytes());
    push_row(&mut out, width, &biz.currency_symbol, "Subtotal:", cart.subtotal);
    if cart.discount_total > 0.0 {
        push_row(&mut out, width, &biz.currency_symbol, "Discount:", -cart.discount_total);
    }
    if cart.tax_total > 0.0 {
        push_row(&mut out, width, &biz.currency_symbol, "Tax:", cart.tax_total);
    }
    out.extend_from_slice(&[0x1B, 0x45, 0x01]);
    push_row(&mut out, width, &biz.currency_symbol, "TOTAL:", cart.grand_total);
    out.extend_from_slice(&[0x1B, 0x45, 0x00]);
    push_row(&mut out, width, &biz.currency_symbol, "Paid:", cart.paid_amount);
    if cart.due_amount > 0.0 {
        push_row(&mut out, width, &biz.currency_symbol, "Due:", cart.due_amount);
    }

    // Center footer + cut
    out.extend_from_slice(&[0x1B, 0x61, 0x01]);
    out.extend_from_slice(b"\nThank you! Visit again.\n\n\n");
    out.extend_from_slice(&[0x1D, 0x56, 0x41, 0x03]); // GS V A 3 partial cut

    if kick_drawer {
        out.extend_from_slice(&[0x1B, 0x70, 0x00, 0x19, 0xFA]);
    }
    out
}

/// Generates TSPL commands for barcode/price label thermal printers.
pub fn build_tspl_label(
    shop_name: &str,
    item_name: &str,
    barcode: &str,
    price_text: &str,
    width_mm: u32,
    height_mm: u32,
    copies: u32,
) -> String {
    format!(
        "SIZE {width_mm} mm, {height_mm} mm\nGAP 2 mm, 0 mm\nCLS\n\
         TEXT 20,15,\"2\",0,1,1,\"{shop_name}\"\n\
         TEXT 20,45,\"3\",0,1,1,\"{item_name}\"\n\
         BARCODE 20,80,\"128\",48,1,0,2,2,\"{barcode}\"\n\
         TEXT 20,155,\"3\",0,1,1,\"{price_text}\"\n\
         PRINT {copies},1\n"
    )
}
