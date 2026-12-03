use base64::{engine::general_purpose::STANDARD as B64, Engine as _};
use serde::{Deserialize, Serialize};

/// Supported tax calculation modes in KhataOne.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize)]
#[serde(rename_all = "snake_case")]
pub enum TaxMode {
    None,
    IndiaGst,
    UaeVat,
    SaudiZatca,
}

impl TaxMode {
    pub fn from_str(s: &str) -> Self {
        match s {
            "none" => Self::None,
            "uae_vat" => Self::UaeVat,
            "saudi_zatca" => Self::SaudiZatca,
            _ => Self::IndiaGst,
        }
    }
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct LineTaxResult {
    pub taxable_value: f64,
    pub cgst: f64,
    pub sgst: f64,
    pub igst: f64,
    pub cess: f64,
    pub total_tax: f64,
    pub line_total: f64,
}

pub fn round2(v: f64) -> f64 {
    (v * 100.0).round() / 100.0
}

/// Computes line-level taxable value and GST/VAT split (handles both tax-inclusive and exclusive prices).
pub fn compute_line_tax(
    qty: f64,
    unit_price: f64,
    discount_amount: f64,
    tax_rate: f64,
    cess_rate: f64,
    tax_inclusive: bool,
    is_interstate: bool,
    mode: TaxMode,
) -> LineTaxResult {
    let gross = (qty * unit_price - discount_amount).max(0.0);
    if mode == TaxMode::None || (tax_rate <= 0.0 && cess_rate <= 0.0) {
        let g = round2(gross);
        return LineTaxResult {
            taxable_value: g,
            cgst: 0.0,
            sgst: 0.0,
            igst: 0.0,
            cess: 0.0,
            total_tax: 0.0,
            line_total: g,
        };
    }

    let combined_rate = tax_rate + cess_rate;
    let taxable = if tax_inclusive {
        gross / (1.0 + combined_rate / 100.0)
    } else {
        gross
    };

    let main_tax = taxable * (tax_rate / 100.0);
    let cess = round2(taxable * (cess_rate / 100.0));

    let (cgst, sgst, igst) = if mode == TaxMode::IndiaGst && !is_interstate {
        let half = round2(main_tax / 2.0);
        (half, round2(main_tax) - half, 0.0)
    } else {
        (0.0, 0.0, round2(main_tax))
    };

    let total_tax = round2(cgst + sgst + igst + cess);
    let taxable_r = round2(taxable);
    let line_total = if tax_inclusive {
        round2(gross)
    } else {
        round2(taxable_r + total_tax)
    };

    LineTaxResult {
        taxable_value: taxable_r,
        cgst,
        sgst,
        igst,
        cess,
        total_tax,
        line_total,
    }
}

/// Validates a 15-character Indian GSTIN format and state prefix.
pub fn validate_gstin(gstin: &str) -> bool {
    let g = gstin.trim().to_uppercase();
    if g.len() != 15 {
        return false;
    }
    let bytes = g.as_bytes();
    let state_ok = bytes[0].is_ascii_digit() && bytes[1].is_ascii_digit();
    let pan_ok = bytes[2..7].iter().all(|b| b.is_ascii_uppercase())
        && bytes[7..11].iter().all(|b| b.is_ascii_digit())
        && bytes[11].is_ascii_uppercase();
    let tail_ok = bytes[12].is_ascii_alphanumeric() && bytes[13] == b'Z' && bytes[14].is_ascii_alphanumeric();
    state_ok && pan_ok && tail_ok
}

/// Generates Saudi ZATCA Phase 1 Base64 TLV QR payload (Tags 1..5).
pub fn generate_zatca_tlv_qr(
    seller_name: &str,
    vat_number: &str,
    iso_timestamp: &str,
    invoice_total: f64,
    vat_total: f64,
) -> String {
    fn push_tlv(buf: &mut Vec<u8>, tag: u8, val: &str) {
        let bytes = val.as_bytes();
        let len = bytes.len().min(255) as u8;
        buf.push(tag);
        buf.push(len);
        buf.extend_from_slice(&bytes[..len as usize]);
    }
    let mut out = Vec::with_capacity(128);
    push_tlv(&mut out, 1, seller_name);
    push_tlv(&mut out, 2, vat_number);
    push_tlv(&mut out, 3, iso_timestamp);
    push_tlv(&mut out, 4, &format!("{:.2}", invoice_total));
    push_tlv(&mut out, 5, &format!("{:.2}", vat_total));
    B64.encode(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn test_india_gst_inclusive_split() {
        let res = compute_line_tax(2.0, 118.0, 0.0, 18.0, 0.0, true, false, TaxMode::IndiaGst);
        assert_eq!(res.taxable_value, 200.0);
        assert_eq!(res.cgst, 18.0);
        assert_eq!(res.sgst, 18.0);
        assert_eq!(res.igst, 0.0);
        assert_eq!(res.line_total, 236.0);
    }

    #[test]
    fn test_india_gst_interstate() {
        let res = compute_line_tax(1.0, 100.0, 0.0, 18.0, 0.0, false, true, TaxMode::IndiaGst);
        assert_eq!(res.igst, 18.0);
        assert_eq!(res.cgst, 0.0);
        assert_eq!(res.line_total, 118.0);
    }

    #[test]
    fn test_gstin_validation() {
        assert!(validate_gstin("27AAPFU0939F1ZV"));
        assert!(!validate_gstin("INVALID123"));
    }

    #[test]
    fn test_zatca_tlv() {
        let qr = generate_zatca_tlv_qr("KhataOne Shop", "300000000000003", "2026-12-03T08:00:00Z", 115.0, 15.0);
        assert!(!qr.is_empty());
    }
}
