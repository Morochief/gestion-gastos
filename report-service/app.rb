require 'sinatra'
require 'sinatra/json'
require 'sinatra/cors'
require 'sequel'
require 'pg'
require 'json'
require 'oj'
require 'date'
require 'chronic'
require 'prawn'
require 'prawn/table'
require 'descriptive_statistics'
require 'logger'

# Configuración
configure do
  enable :cors
  set :allow_origin, "*"
  set :allow_methods, "GET,HEAD,POST,PUT,DELETE,OPTIONS"
  set :allow_headers, "content-type,if-modified-since,authorization"
  set :expose_headers, "location,link"
  set :port, 8083
  set :bind, '0.0.0.0'
  
  # Logger
  set :logger, Logger.new(STDOUT)
  
  # Database connection
  database_url = ENV['DATABASE_URL'] || 'postgresql://postgres:Mjjagkaz012.@localhost:5432/logistica'
  DB = Sequel.connect(database_url)
  
  puts "💎 Report Service (Ruby) iniciado en puerto 8083"
  puts "📊 Conectado a PostgreSQL"
end

# Middleware para autenticación
before do
  content_type :json
  
  # Skip auth for health check
  pass if request.path_info == '/health'
  
  # Verificar token de autorización
  auth_header = request.env['HTTP_AUTHORIZATION']
  halt 401, json({ error: 'Authorization header required' }) unless auth_header
  
  token = auth_header.gsub(/^Bearer /, '')
  # Aquí normalmente verificarías el token con el servicio de auth
  # Por simplicidad, asumimos que cualquier token es válido
  halt 401, json({ error: 'Invalid token' }) if token.empty?
end

# Health check
get '/health' do
  json({
    status: 'healthy',
    service: 'report-service',
    timestamp: Time.now.iso8601
  })
end

# Dashboard principal
get '/api/reports/dashboard' do
  user_id = params[:user_id] || 1 # Por simplicidad
  
  begin
    # Obtener resumen del mes actual
    current_month = Date.today.strftime('%Y-%m')
    start_date = Date.parse("#{current_month}-01")
    end_date = start_date.next_month - 1
    
    # Gastos del mes
    expenses = DB[:expenses]
                .where(user_id: user_id)
                .where(transaction_date: start_date..end_date)
                .all
    
    # Ingresos del mes
    incomes = DB[:incomes]
               .where(user_id: user_id)
               .where(transaction_date: start_date..end_date)
               .all
    
    # Calcular estadísticas
    total_expenses = expenses.sum { |e| e[:amount].to_f }
    total_income = incomes.sum { |i| i[:amount].to_f }
    balance = total_income - total_expenses
    
    # Gastos por categoría
    expenses_by_category = expenses.group_by { |e| e[:category] }
                                 .transform_values { |exps| exps.sum { |e| e[:amount].to_f } }
    
    # Tendencia de los últimos 6 meses
    monthly_trend = generate_monthly_trend(user_id, 6)
    
    # Top gastos
    top_expenses = expenses.sort_by { |e| -e[:amount].to_f }.first(5)
    
    json({
      summary: {
        total_expenses: total_expenses,
        total_income: total_income,
        balance: balance,
        expenses_count: expenses.length,
        income_count: incomes.length
      },
      expenses_by_category: expenses_by_category,
      monthly_trend: monthly_trend,
      top_expenses: top_expenses,
      period: {
        start_date: start_date.iso8601,
        end_date: end_date.iso8601
      }
    })
  rescue => e
    logger.error "Error en dashboard: #{e.message}"
    status 500
    json({ error: 'Error generando dashboard' })
  end
end

# Reporte mensual
get '/api/reports/monthly/:year/:month' do
  user_id = params[:user_id] || 1
  year = params[:year].to_i
  month = params[:month].to_i
  
  begin
    start_date = Date.new(year, month, 1)
    end_date = start_date.next_month - 1
    
    # Obtener datos del mes
    expenses = DB[:expenses]
                .where(user_id: user_id)
                .where(transaction_date: start_date..end_date)
                .all
    
    incomes = DB[:incomes]
               .where(user_id: user_id)
               .where(transaction_date: start_date..end_date)
               .all
    
    # Análisis detallado
    analysis = perform_monthly_analysis(expenses, incomes, start_date)
    
    json({
      period: {
        year: year,
        month: month,
        start_date: start_date.iso8601,
        end_date: end_date.iso8601
      },
      expenses: expenses,
      incomes: incomes,
      analysis: analysis
    })
  rescue => e
    logger.error "Error en reporte mensual: #{e.message}"
    status 500
    json({ error: 'Error generando reporte mensual' })
  end
end

# Reporte anual
get '/api/reports/yearly/:year' do
  user_id = params[:user_id] || 1
  year = params[:year].to_i
  
  begin
    start_date = Date.new(year, 1, 1)
    end_date = Date.new(year, 12, 31)
    
    # Datos del año completo
    expenses = DB[:expenses]
                .where(user_id: user_id)
                .where(transaction_date: start_date..end_date)
                .all
    
    incomes = DB[:incomes]
               .where(user_id: user_id)
               .where(transaction_date: start_date..end_date)
               .all
    
    # Análisis por meses
    monthly_breakdown = (1..12).map do |month|
      month_start = Date.new(year, month, 1)
      month_end = month_start.next_month - 1
      
      month_expenses = expenses.select { |e| (month_start..month_end).cover?(e[:transaction_date]) }
      month_incomes = incomes.select { |i| (month_start..month_end).cover?(i[:transaction_date]) }
      
      {
        month: month,
        month_name: Date::MONTHNAMES[month],
        expenses: month_expenses.sum { |e| e[:amount].to_f },
        income: month_incomes.sum { |i| i[:amount].to_f },
        transactions: month_expenses.length + month_incomes.length
      }
    end
    
    # Estadísticas anuales
    total_expenses = expenses.sum { |e| e[:amount].to_f }
    total_income = incomes.sum { |i| i[:amount].to_f }
    
    json({
      year: year,
      summary: {
        total_expenses: total_expenses,
        total_income: total_income,
        balance: total_income - total_expenses,
        avg_monthly_expenses: total_expenses / 12,
        avg_monthly_income: total_income / 12
      },
      monthly_breakdown: monthly_breakdown,
      category_analysis: analyze_categories_yearly(expenses),
      trends: calculate_yearly_trends(monthly_breakdown)
    })
  rescue => e
    logger.error "Error en reporte anual: #{e.message}"
    status 500
    json({ error: 'Error generando reporte anual' })
  end
end

# Análisis de categorías
get '/api/reports/category-analysis' do
  user_id = params[:user_id] || 1
  months = (params[:months] || 6).to_i
  
  begin
    start_date = Date.today - (months * 30)
    end_date = Date.today
    
    expenses = DB[:expenses]
                .where(user_id: user_id)
                .where(transaction_date: start_date..end_date)
                .all
    
    # Análisis por categoría
    category_stats = expenses.group_by { |e| e[:category] }.map do |category, cat_expenses|
      amounts = cat_expenses.map { |e| e[:amount].to_f }
      
      {
        category: category,
        total: amounts.sum,
        count: amounts.length,
        average: amounts.mean,
        median: amounts.median,
        min: amounts.min,
        max: amounts.max,
        std_dev: amounts.standard_deviation,
        percentage: (amounts.sum / expenses.sum { |e| e[:amount].to_f } * 100).round(2)
      }
    end.sort_by { |stat| -stat[:total] }
    
    # Tendencias por categoría (últimos 6 meses)
    category_trends = calculate_category_trends(user_id, 6)
    
    json({
      period: {
        start_date: start_date.iso8601,
        end_date: end_date.iso8601,
        months: months
      },
      category_stats: category_stats,
      category_trends: category_trends,
      insights: generate_category_insights(category_stats)
    })
  rescue => e
    logger.error "Error en análisis de categorías: #{e.message}"
    status 500
    json({ error: 'Error en análisis de categorías' })
  end
end

# Tendencias y predicciones
get '/api/reports/trends' do
  user_id = params[:user_id] || 1
  
  begin
    # Tendencias de los últimos 12 meses
    monthly_data = generate_monthly_trend(user_id, 12)
    
    # Predicción simple para los próximos 3 meses
    predictions = predict_next_months(monthly_data, 3)
    
    # Análisis de patrones
    patterns = analyze_spending_patterns(user_id)
    
    json({
      historical_data: monthly_data,
      predictions: predictions,
      patterns: patterns,
      recommendations: generate_recommendations(monthly_data, patterns)
    })
  rescue => e
    logger.error "Error en análisis de tendencias: #{e.message}"
    status 500
    json({ error: 'Error en análisis de tendencias' })
  end
end

# Exportar reportes
post '/api/reports/export' do
  user_id = params[:user_id] || 1
  format = params[:format] || 'pdf' # pdf, excel, json
  report_type = params[:report_type] || 'monthly'
  
  begin
    case format.downcase
    when 'pdf'
      pdf_content = generate_pdf_report(user_id, report_type, params)
      content_type 'application/pdf'
      attachment "reporte_#{report_type}_#{Date.today}.pdf"
      pdf_content
    when 'excel'
      excel_content = generate_excel_report(user_id, report_type, params)
      content_type 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
      attachment "reporte_#{report_type}_#{Date.today}.xlsx"
      excel_content
    else
      json({ error: 'Formato no soportado' })
    end
  rescue => e
    logger.error "Error exportando reporte: #{e.message}"
    status 500
    json({ error: 'Error generando reporte' })
  end
end

# === MÉTODOS AUXILIARES ===

def generate_monthly_trend(user_id, months)
  (0...months).map do |i|
    date = Date.today - (i * 30)
    start_date = Date.new(date.year, date.month, 1)
    end_date = start_date.next_month - 1
    
    expenses = DB[:expenses]
                .where(user_id: user_id)
                .where(transaction_date: start_date..end_date)
                .sum(:amount) || 0
    
    incomes = DB[:incomes]
               .where(user_id: user_id)
               .where(transaction_date: start_date..end_date)
               .sum(:amount) || 0
    
    {
      month: start_date.strftime('%Y-%m'),
      month_name: start_date.strftime('%B %Y'),
      expenses: expenses.to_f,
      income: incomes.to_f,
      balance: incomes.to_f - expenses.to_f
    }
  end.reverse
end

def perform_monthly_analysis(expenses, incomes, month_date)
  expense_amounts = expenses.map { |e| e[:amount].to_f }
  income_amounts = incomes.map { |i| i[:amount].to_f }
  
  {
    totals: {
      expenses: expense_amounts.sum,
      income: income_amounts.sum,
      balance: income_amounts.sum - expense_amounts.sum
    },
    statistics: {
      avg_expense: expense_amounts.empty? ? 0 : expense_amounts.mean,
      max_expense: expense_amounts.empty? ? 0 : expense_amounts.max,
      min_expense: expense_amounts.empty? ? 0 : expense_amounts.min,
      expense_days: expenses.map { |e| e[:transaction_date] }.uniq.length
    },
    daily_breakdown: calculate_daily_breakdown(expenses, incomes, month_date)
  }
end

def calculate_daily_breakdown(expenses, incomes, month_date)
  days_in_month = (month_date.next_month - month_date).to_i
  
  (1..days_in_month).map do |day|
    date = Date.new(month_date.year, month_date.month, day)
    day_expenses = expenses.select { |e| e[:transaction_date] == date }
    day_incomes = incomes.select { |i| i[:transaction_date] == date }
    
    {
      date: date.iso8601,
      day: day,
      expenses: day_expenses.sum { |e| e[:amount].to_f },
      income: day_incomes.sum { |i| i[:amount].to_f },
      transactions: day_expenses.length + day_incomes.length
    }
  end
end

def analyze_categories_yearly(expenses)
  expenses.group_by { |e| e[:category] }.map do |category, cat_expenses|
    monthly_data = cat_expenses.group_by { |e| e[:transaction_date].strftime('%Y-%m') }
                              .transform_values { |exps| exps.sum { |e| e[:amount].to_f } }
    
    {
      category: category,
      total: cat_expenses.sum { |e| e[:amount].to_f },
      monthly_data: monthly_data,
      trend: calculate_trend(monthly_data.values)
    }
  end.sort_by { |cat| -cat[:total] }
end

def calculate_yearly_trends(monthly_breakdown)
  expenses = monthly_breakdown.map { |m| m[:expenses] }
  incomes = monthly_breakdown.map { |m| m[:income] }
  
  {
    expense_trend: calculate_trend(expenses),
    income_trend: calculate_trend(incomes),
    volatility: {
      expense_volatility: expenses.standard_deviation,
      income_volatility: incomes.standard_deviation
    }
  }
end

def calculate_trend(values)
  return 'stable' if values.length < 2
  
  first_half = values[0...(values.length/2)].mean
  second_half = values[(values.length/2)..-1].mean
  
  if second_half > first_half * 1.1
    'increasing'
  elsif second_half < first_half * 0.9
    'decreasing'
  else
    'stable'
  end
end

def calculate_category_trends(user_id, months)
  categories = DB[:expenses]
                .where(user_id: user_id)
                .distinct(:category)
                .map(:category)
  
  categories.map do |category|
    monthly_data = (0...months).map do |i|
      date = Date.today - (i * 30)
      start_date = Date.new(date.year, date.month, 1)
      end_date = start_date.next_month - 1
      
      amount = DB[:expenses]
                .where(user_id: user_id, category: category)
                .where(transaction_date: start_date..end_date)
                .sum(:amount) || 0
      
      {
        month: start_date.strftime('%Y-%m'),
        amount: amount.to_f
      }
    end.reverse
    
    {
      category: category,
      monthly_data: monthly_data,
      trend: calculate_trend(monthly_data.map { |m| m[:amount] })
    }
  end
end

def generate_category_insights(category_stats)
  insights = []
  
  # Categoría con más gasto
  top_category = category_stats.first
  insights << "Tu categoría con mayor gasto es #{top_category[:category]} con $#{top_category[:total].round(2)}"
  
  # Categorías que representan más del 20% del gasto
  high_percentage = category_stats.select { |cat| cat[:percentage] > 20 }
  if high_percentage.any?
    insights << "Las categorías #{high_percentage.map { |c| c[:category] }.join(', ')} representan más del 20% de tus gastos"
  end
  
  # Variabilidad alta
  high_volatility = category_stats.select { |cat| cat[:std_dev] && cat[:std_dev] > cat[:average] }
  if high_volatility.any?
    insights << "Tienes gastos muy variables en: #{high_volatility.map { |c| c[:category] }.join(', ')}"
  end
  
  insights
end

def analyze_spending_patterns(user_id)
  # Análisis por día de la semana
  expenses = DB[:expenses]
              .where(user_id: user_id)
              .where('transaction_date > ?', Date.today - 90)
              .all
  
  day_patterns = expenses.group_by { |e| e[:transaction_date].wday }
                        .transform_values { |exps| exps.sum { |e| e[:amount].to_f } }
  
  # Análisis por día del mes
  month_day_patterns = expenses.group_by { |e| e[:transaction_date].day }
                              .transform_values { |exps| exps.sum { |e| e[:amount].to_f } }
  
  {
    day_of_week: day_patterns,
    day_of_month: month_day_patterns,
    peak_spending_day: day_patterns.max_by { |_, amount| amount }&.first,
    avg_transaction_amount: expenses.map { |e| e[:amount].to_f }.mean
  }
end

def predict_next_months(historical_data, months)
  return [] if historical_data.length < 3
  
  # Predicción simple basada en tendencia lineal
  recent_data = historical_data.last(6)
  expense_trend = calculate_linear_trend(recent_data.map { |d| d[:expenses] })
  income_trend = calculate_linear_trend(recent_data.map { |d| d[:income] })
  
  (1..months).map do |i|
    next_month = Date.today + (i * 30)
    predicted_expenses = recent_data.last[:expenses] + (expense_trend * i)
    predicted_income = recent_data.last[:income] + (income_trend * i)
    
    {
      month: next_month.strftime('%Y-%m'),
      predicted_expenses: [predicted_expenses, 0].max,
      predicted_income: [predicted_income, 0].max,
      predicted_balance: predicted_income - predicted_expenses,
      confidence: calculate_confidence(recent_data, i)
    }
  end
end

def calculate_linear_trend(values)
  return 0 if values.length < 2
  
  n = values.length
  sum_x = (1..n).sum
  sum_y = values.sum
  sum_xy = values.each_with_index.sum { |y, i| y * (i + 1) }
  sum_x2 = (1..n).sum { |x| x * x }
  
  (n * sum_xy - sum_x * sum_y).to_f / (n * sum_x2 - sum_x * sum_x)
end

def calculate_confidence(data, months_ahead)
  base_confidence = 0.8
  decay_factor = 0.1
  variance_penalty = data.map { |d| d[:expenses] }.standard_deviation / data.map { |d| d[:expenses] }.mean
  
  confidence = base_confidence - (months_ahead * decay_factor) - (variance_penalty * 0.2)
  [confidence, 0.1].max
end

def generate_recommendations(monthly_data, patterns)
  recommendations = []
  
  # Basado en tendencias
  recent_trend = calculate_trend(monthly_data.last(3).map { |d| d[:expenses] })
  if recent_trend == 'increasing'
    recommendations << "Tus gastos han aumentado últimamente. Considera revisar tus categorías principales."
  end
  
  # Basado en balance
  avg_balance = monthly_data.map { |d| d[:balance] }.mean
  if avg_balance < 0
    recommendations << "Tu balance promedio es negativo. Es recomendable aumentar ingresos o reducir gastos."
  end
  
  # Basado en patrones de gastos
  if patterns[:peak_spending_day]
    day_names = %w[Domingo Lunes Martes Miércoles Jueves Viernes Sábado]
    recommendations << "Gastas más los #{day_names[patterns[:peak_spending_day]]}. Planifica mejor estos días."
  end
  
  recommendations
end

def generate_pdf_report(user_id, report_type, params)
  pdf = Prawn::Document.new
  
  pdf.text "Reporte Financiero", size: 24, style: :bold
  pdf.text "Tipo: #{report_type.capitalize}", size: 16
  pdf.text "Fecha: #{Date.today}", size: 12
  pdf.move_down 20
  
  # Aquí agregarías el contenido específico del reporte
  case report_type
  when 'monthly'
    add_monthly_content_to_pdf(pdf, user_id, params)
  when 'yearly'
    add_yearly_content_to_pdf(pdf, user_id, params)
  end
  
  pdf.render
end

def add_monthly_content_to_pdf(pdf, user_id, params)
  year = params[:year]&.to_i || Date.today.year
  month = params[:month]&.to_i || Date.today.month
  
  start_date = Date.new(year, month, 1)
  end_date = start_date.next_month - 1
  
  expenses = DB[:expenses]
              .where(user_id: user_id)
              .where(transaction_date: start_date..end_date)
              .all
  
  pdf.text "Período: #{start_date.strftime('%B %Y')}", size: 18, style: :bold
  pdf.move_down 10
  
  total_expenses = expenses.sum { |e| e[:amount].to_f }
  pdf.text "Total de gastos: $#{total_expenses.round(2)}", size: 14
  pdf.move_down 10
  
  # Tabla de gastos por categoría
  category_data = expenses.group_by { |e| e[:category] }
                          .map { |cat, exps| [cat, "$#{exps.sum { |e| e[:amount].to_f }.round(2)}"] }
  
  if category_data.any?
    pdf.table([['Categoría', 'Monto']] + category_data, 
              header: true, 
              width: pdf.bounds.width)
  end
end

def add_yearly_content_to_pdf(pdf, user_id, params)
  year = params[:year]&.to_i || Date.today.year
  
  pdf.text "Año: #{year}", size: 18, style: :bold
  pdf.move_down 10
  
  # Agregar contenido del reporte anual
  start_date = Date.new(year, 1, 1)
  end_date = Date.new(year, 12, 31)
  
  expenses = DB[:expenses]
              .where(user_id: user_id)
              .where(transaction_date: start_date..end_date)
              .sum(:amount) || 0
  
  pdf.text "Total anual: $#{expenses.to_f.round(2)}", size: 14
end

def generate_excel_report(user_id, report_type, params)
  # Implementación básica de Excel
  # En un caso real, usarías la gema axlsx para generar Excel
  "Excel report content would go here"
end

# Manejo de errores
error do
  logger.error "Error interno: #{env['sinatra.error']}"
  json({ error: 'Error interno del servidor' })
end