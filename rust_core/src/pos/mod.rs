use crate::db::models::{CreateInvoiceLine, PaymentSplit};
use crate::tax::{compute_line_tax, round2, LineTaxResult, TaxMode};
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct ComputedCart {
    pub lines: Vec<LineTaxResult>,
    pub subtotal: f64,
    pub discount_total: f64,
    pub tax_total: f64,
    pub round_off: f64,
    pub grand_total: f64,
    pub paid_amount: f64,
    pub due_amount: f64,
    pub status: String,
}

/// Evaluates wholesale tier unit price given purchased quantity and sorted/unsorted tier rules `(min_qty, unit_price)`.
pub fn resolve_tier_price(base_price: f64, qty: f64, tiers: &[(f64, f64)]) -> f64 {
    let mut best_min = 0.0_f64;
    let mut chosen = base_price;
    for &(min_qty, tier_price) in tiers {
        if qty >= min_qty && min_qty >= best_min {
            best_min = min_qty;
            chosen = tier_price;
        }
    }
    chosen
}

/// Computes full POS cart totals, round-off to nearest rupee/unit, and paid vs due status.
pub fn compute_cart(
    lines: &[CreateInvoiceLine],
    bill_discount: f64,
    is_interstate: bool,
    tax_mode: TaxMode,
    payments: &[PaymentSplit],
) -> ComputedCart {
    let mut computed_lines = Vec::with_capacity(lines.len());
    let mut subtotal = 0.0;
    let mut line_discounts = 0.0;
    let mut tax_total = 0.0;
    let mut sum_line_totals = 0.0;

    for l in lines {
        let res = compute_line_tax(
            l.qty,
            l.unit_price,
            l.discount_amount,
            l.tax_rate,
            l.cess_rate,
            l.tax_inclusive,
            is_interstate,
            tax_mode,
        );
        subtotal += res.taxable_value;
        line_discounts += l.discount_amount;
        tax_total += res.total_tax;
        sum_line_totals += res.line_total;
        computed_lines.push(res);
    }

    let raw_total = (sum_line_totals - bill_discount).max(0.0);
    let rounded_total = raw_total.round();
    let round_off = round2(rounded_total - raw_total);

    let paid_amount = round2(payments.iter().map(|p| p.amount.max(0.0)).sum());
    let due_amount = round2((rounded_total - paid_amount).max(0.0));
    let status = if due_amount <= 0.009 {
        "paid".to_string()
    } else if paid_amount > 0.0 {
        "partial".to_string()
    } else {
        "unpaid".to_string()
    };

    ComputedCart {
        lines: computed_lines,
        subtotal: round2(subtotal),
        discount_total: round2(line_discounts + bill_discount),
        tax_total: round2(tax_total),
        round_off,
        grand_total: round2(rounded_total),
        paid_amount,
        due_amount,
        status,
    }
}

/// Builds a standard NPCI UPI deep-link / QR payload string.
pub fn build_upi_qr_uri(upi_id: &str, payee_name: &str, amount: f64, bill_no: &str) -> String {
    let clean_name = payee_name.replace(' ', "%20");
    format!(
        "upi://pay?pa={}&pn={}&am={:.2}&cu=INR&tn=Bill%20{}",
        upi_id.trim(),
        clean_name,
        amount.max(0.0),
        bill_no
    )
}
