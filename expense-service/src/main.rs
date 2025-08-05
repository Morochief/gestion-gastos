use actix_cors::Cors;
use actix_web::{web, App, HttpServer, Result, middleware::Logger};
use sqlx::{PgPool, postgres::PgPoolOptions};
use std::env;

mod handlers;
mod models;
mod services;
mod middleware;
mod utils;

use handlers::{expense_handlers, income_handlers, health_handler};

#[actix_web::main]
async fn main() -> std::io::Result<()> {
    env_logger::init();
    
    // Database connection
    let database_url = env::var("DATABASE_URL")
        .unwrap_or_else(|_| "postgresql://postgres:Mjjagkaz012.@localhost:5432/logistica".to_string());
    
    let pool = PgPoolOptions::new()
        .max_connections(10)
        .connect(&database_url)
        .await
        .expect("Error conectando a PostgreSQL");

    // Run migrations
    sqlx::migrate!("./migrations")
        .run(&pool)
        .await
        .expect("Error ejecutando migraciones");

    println!("🦀 Expense Service (Rust) iniciado en puerto 8082");
    println!("📊 Conectado a PostgreSQL");

    HttpServer::new(move || {
        let cors = Cors::default()
            .allow_any_origin()
            .allow_any_method()
            .allow_any_header()
            .max_age(3600);

        App::new()
            .app_data(web::Data::new(pool.clone()))
            .wrap(Logger::default())
            .wrap(cors)
            .wrap(middleware::auth::Auth)
            .service(
                web::scope("/api")
                    .service(health_handler::health)
                    .service(
                        web::scope("/expenses")
                            .service(expense_handlers::get_expenses)
                            .service(expense_handlers::create_expense)
                            .service(expense_handlers::get_expense_by_id)
                            .service(expense_handlers::update_expense)
                            .service(expense_handlers::delete_expense)
                            .service(expense_handlers::get_categories)
                            .service(expense_handlers::get_summary)
                    )
                    .service(
                        web::scope("/income")
                            .service(income_handlers::get_incomes)
                            .service(income_handlers::create_income)
                            .service(income_handlers::get_income_by_id)
                            .service(income_handlers::update_income)
                            .service(income_handlers::delete_income)
                    )
            )
    })
    .bind("0.0.0.0:8082")?
    .run()
    .await
}

// Create tables if they don't exist
#[allow(dead_code)]
async fn create_tables(pool: &PgPool) -> Result<(), sqlx::Error> {
    sqlx::query!(
        r#"
        CREATE TABLE IF NOT EXISTS expenses (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            user_id BIGINT NOT NULL,
            amount DECIMAL(15,2) NOT NULL,
            category VARCHAR(100) NOT NULL,
            subcategory VARCHAR(100),
            description TEXT NOT NULL,
            transaction_date DATE NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
            updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
            tags TEXT[],
            payment_method VARCHAR(50),
            location VARCHAR(200),
            recurring_type VARCHAR(20), -- 'daily', 'weekly', 'monthly', 'yearly', null
            recurring_end_date DATE,
            receipt_url VARCHAR(500),
            notes TEXT
        );

        CREATE TABLE IF NOT EXISTS incomes (
            id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
            user_id BIGINT NOT NULL,
            amount DECIMAL(15,2) NOT NULL,
            source VARCHAR(100) NOT NULL,
            description TEXT NOT NULL,
            transaction_date DATE NOT NULL,
            created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
            updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
            recurring_type VARCHAR(20),
            recurring_end_date DATE,
            tax_deductible BOOLEAN DEFAULT FALSE,
            notes TEXT
        );

        CREATE TABLE IF NOT EXISTS categories (
            id SERIAL PRIMARY KEY,
            name VARCHAR(100) NOT NULL UNIQUE,
            color VARCHAR(7) DEFAULT '#3B82F6',
            icon VARCHAR(50),
            budget_limit DECIMAL(15,2),
            created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
        );

        -- Insert default categories
        INSERT INTO categories (name, color, icon) VALUES
        ('Alimentación', '#EF4444', '🍽️'),
        ('Transporte', '#3B82F6', '🚗'),
        ('Salud', '#22C55E', '🏥'),
        ('Entretenimiento', '#A855F7', '🎬'),
        ('Compras', '#F59E0B', '🛒'),
        ('Servicios', '#06B6D4', '💡'),
        ('Educación', '#84CC16', '📚'),
        ('Hogar', '#8B5CF6', '🏠'),
        ('Viajes', '#EC4899', '✈️'),
        ('Otros', '#6B7280', '📦')
        ON CONFLICT (name) DO NOTHING;

        CREATE INDEX IF NOT EXISTS idx_expenses_user_id ON expenses(user_id);
        CREATE INDEX IF NOT EXISTS idx_expenses_date ON expenses(transaction_date);
        CREATE INDEX IF NOT EXISTS idx_expenses_category ON expenses(category);
        CREATE INDEX IF NOT EXISTS idx_incomes_user_id ON incomes(user_id);
        CREATE INDEX IF NOT EXISTS idx_incomes_date ON incomes(transaction_date);
        "#
    )
    .execute(pool)
    .await?;

    Ok(())
}