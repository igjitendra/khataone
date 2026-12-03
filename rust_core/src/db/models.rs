use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Business {
    pub id: String,
    pub name: String,
    pub phone: String,
    pub email: String,
    pub address: String,
    pub state_code: String,
    pub gstin: String,
    pub tax_mode: String,
    pub currency_code: String,
    pub currency_symbol: String,
    pub upi_id: String,
    pub logo_path: String,
    pub settings_json: String,
    pub created_at: i64,
    pub updated_at: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Product {
    pub id: String,
    pub business_id: String,
    pub category_id: Option<String>,
    pub name: String,
    pub sku: String,
    pub barcode: String,
    pub hsn_code: String,
    pub unit: String,
    pub pack_unit: String,
    pub pack_size: f64,
    pub cost_price: f64,
    pub sell_price: f64,
    pub mrp: f64,
    pub tax_rate: f64,
    pub tax_inclusive: bool,
    pub cess_rate: f64,
    pub stock_qty: f64,
    pub low_stock_alert: f64,
    pub track_expiry: bool,
    pub variants_json: String,
    pub extra_json: String,
    pub is_active: bool,
    pub created_at: i64,
    pub updated_at: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Party {
    pub id: String,
    pub business_id: String,
    pub kind: String,
    pub name: String,
    pub phone: String,
    pub email: String,
    pub gstin: String,
    pub state_code: String,
    pub address: String,
    pub credit_limit: f64,
    pub opening_balance: f64,
    pub balance: f64,
    pub loyalty_points: i64,
    pub notes: String,
    pub created_at: i64,
    pub updated_at: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct PaymentSplit {
    pub mode: String,
    pub amount: f64,
    pub account_id: Option<String>,
    pub ref_no: String,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateInvoiceLine {
    pub product_id: Option<String>,
    pub name: String,
    pub hsn_code: String,
    pub unit: String,
    pub qty: f64,
    pub unit_price: f64,
    pub discount_amount: f64,
    pub tax_rate: f64,
    pub tax_inclusive: bool,
    pub cess_rate: f64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct CreateInvoiceRequest {
    pub business_id: String,
    pub doc_type: String,
    pub party_id: Option<String>,
    pub party_name: String,
    pub place_of_supply: String,
    pub is_interstate: bool,
    pub bill_discount: f64,
    pub notes: String,
    pub lines: Vec<CreateInvoiceLine>,
    pub payments: Vec<PaymentSplit>,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct InvoiceSummary {
    pub id: String,
    pub bill_no: String,
    pub doc_type: String,
    pub party_name: String,
    pub subtotal: f64,
    pub discount_total: f64,
    pub tax_total: f64,
    pub round_off: f64,
    pub grand_total: f64,
    pub paid_amount: f64,
    pub due_amount: f64,
    pub status: String,
    pub created_at: i64,
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct DashboardMetrics {
    pub today_sales: f64,
    pub today_bills: i64,
    pub total_receivable: f64,
    pub total_payable: f64,
    pub low_stock_count: i64,
    pub total_products: i64,
    pub cash_balance: f64,
}
