use serde::{Deserialize, Serialize};
use sqlx::FromRow;
use uuid::Uuid;
use chrono::{Date, DateTime, Utc, NaiveDate};
use rust_decimal::Decimal;
use validator::Validate;

#[derive(Debug, Serialize, Deserialize, FromRow)]
pub struct Expense {
    pub id: Uuid,
    pub user_id: i64,
    pub amount: Decimal,
    pub category: String,
    pub subcategory: Option<String>,
    pub description: String,
    pub transaction_date: NaiveDate,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
    pub tags: Option<Vec<String>>,
    pub payment_method: Option<String>,
    pub location: Option<String>,
    pub recurring_type: Option<String>,
    pub recurring_end_date: Option<NaiveDate>,
    pub receipt_url: Option<String>,
    pub notes: Option<String>,
}

#[derive(Debug, Serialize, Deserialize, FromRow)]
pub struct Income {
    pub id: Uuid,
    pub user_id: i64,
    pub amount: Decimal,
    pub source: String,
    pub description: String,
    pub transaction_date: NaiveDate,
    pub created_at: DateTime<Utc>,
    pub updated_at: DateTime<Utc>,
    pub recurring_type: Option<String>,
    pub recurring_end_date: Option<NaiveDate>,
    pub tax_deductible: bool,
    pub notes: Option<String>,
}

#[derive(Debug, Serialize, Deserialize, FromRow)]
pub struct Category {
    pub id: i32,
    pub name: String,
    pub color: String,
    pub icon: Option<String>,
    pub budget_limit: Option<Decimal>,
    pub created_at: DateTime<Utc>,
}

#[derive(Debug, Deserialize, Validate)]
pub struct CreateExpenseRequest {
    #[validate(range(min = 0.01))]
    pub amount: f64,
    
    #[validate(length(min = 1, max = 100))]
    pub category: String,
    
    #[validate(length(max = 100))]
    pub subcategory: Option<String>,
    
    #[validate(length(min = 1, max = 500))]
    pub description: String,
    
    pub transaction_date: String, // Format: YYYY-MM-DD
    pub tags: Option<Vec<String>>,
    
    #[validate(length(max = 50))]
    pub payment_method: Option<String>,
    
    #[validate(length(max = 200))]
    pub location: Option<String>,
    
    pub recurring_type: Option<String>, // 'daily', 'weekly', 'monthly', 'yearly'
    pub recurring_end_date: Option<String>,
    
    #[validate(url)]
    pub receipt_url: Option<String>,
    
    #[validate(length(max = 1000))]
    pub notes: Option<String>,
}

#[derive(Debug, Deserialize, Validate)]
pub struct UpdateExpenseRequest {
    #[validate(range(min = 0.01))]
    pub amount: Option<f64>,
    
    #[validate(length(min = 1, max = 100))]
    pub category: Option<String>,
    
    #[validate(length(max = 100))]
    pub subcategory: Option<String>,
    
    #[validate(length(min = 1, max = 500))]
    pub description: Option<String>,
    
    pub transaction_date: Option<String>,
    pub tags: Option<Vec<String>>,
    
    #[validate(length(max = 50))]
    pub payment_method: Option<String>,
    
    #[validate(length(max = 200))]
    pub location: Option<String>,
    
    pub recurring_type: Option<String>,
    pub recurring_end_date: Option<String>,
    
    #[validate(url)]
    pub receipt_url: Option<String>,
    
    #[validate(length(max = 1000))]
    pub notes: Option<String>,
}

#[derive(Debug, Deserialize, Validate)]
pub struct CreateIncomeRequest {
    #[validate(range(min = 0.01))]
    pub amount: f64,
    
    #[validate(length(min = 1, max = 100))]
    pub source: String,
    
    #[validate(length(min = 1, max = 500))]
    pub description: String,
    
    pub transaction_date: String,
    pub recurring_type: Option<String>,
    pub recurring_end_date: Option<String>,
    pub tax_deductible: Option<bool>,
    
    #[validate(length(max = 1000))]
    pub notes: Option<String>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct ExpenseSummary {
    pub total_expenses: Decimal,
    pub total_income: Decimal,
    pub balance: Decimal,
    pub expenses_by_category: std::collections::HashMap<String, Decimal>,
    pub monthly_trend: Vec<MonthlyData>,
    pub top_expenses: Vec<Expense>,
}

#[derive(Debug, Serialize, Deserialize)]
pub struct MonthlyData {
    pub month: String,
    pub expenses: Decimal,
    pub income: Decimal,
    pub balance: Decimal,
}

#[derive(Debug, Deserialize)]
pub struct ExpenseQuery {
    pub start_date: Option<String>,
    pub end_date: Option<String>,
    pub category: Option<String>,
    pub min_amount: Option<f64>,
    pub max_amount: Option<f64>,
    pub page: Option<i64>,
    pub limit: Option<i64>,
    pub sort_by: Option<String>, // 'date', 'amount', 'category'
    pub sort_order: Option<String>, // 'asc', 'desc'
}

impl Default for ExpenseQuery {
    fn default() -> Self {
        Self {
            start_date: None,
            end_date: None,
            category: None,
            min_amount: None,
            max_amount: None,
            page: Some(1),
            limit: Some(50),
            sort_by: Some("transaction_date".to_string()),
            sort_order: Some("desc".to_string()),
        }
    }
}

#[derive(Debug, Serialize)]
pub struct PaginatedResponse<T> {
    pub data: Vec<T>,
    pub total: i64,
    pub page: i64,
    pub limit: i64,
    pub pages: i64,
}