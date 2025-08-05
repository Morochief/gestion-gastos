# Expense Tracker Multi-Tech Makefile - Windows Optimized
# Gestión completa de microservicios

.PHONY: help build start stop restart logs clean test deps install

# Variables
COMPOSE_FILE = docker-compose.yml
PROJECT_NAME = expense-tracker

# Default target
help: ## Mostrar esta ayuda
	@echo "🏦 Expense Tracker - Sistema Multi-Tecnología"
	@echo "==============================================="
	@echo ""
	@echo "Comandos disponibles:"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-20s\033[0m %s\n", $$1, $$2}'

# Build and deployment
build: ## Construir todas las imágenes Docker
	@echo "🔨 Construyendo todas las imágenes..."
	docker-compose -f $(COMPOSE_FILE) build --parallel

build-no-cache: ## Construir sin cache
	@echo "🔨 Construyendo sin cache..."
	docker-compose -f $(COMPOSE_FILE) build --no-cache --parallel

start: ## Iniciar todos los servicios
	@echo "🚀 Iniciando Expense Tracker..."
	docker-compose -f $(COMPOSE_FILE) up -d

start-dev: ## Iniciar en modo desarrollo (con logs)
	@echo "🔧 Iniciando en modo desarrollo..."
	docker-compose -f $(COMPOSE_FILE) up

stop: ## Detener todos los servicios
	@echo "🛑 Deteniendo servicios..."
	docker-compose -f $(COMPOSE_FILE) down

restart: stop start ## Reiniciar todos los servicios

# Database management
db-reset: ## Resetear base de datos
	@echo "🗃️ Reseteando base de datos..."
	docker-compose -f $(COMPOSE_FILE) down -v
	docker-compose -f $(COMPOSE_FILE) up -d postgres
	@echo "⏳ Esperando a que PostgreSQL esté listo..."
	timeout 10
	docker-compose -f $(COMPOSE_FILE) up -d

db-shell: ## Conectar a PostgreSQL
	@echo "💻 Conectando a PostgreSQL..."
	docker-compose -f $(COMPOSE_FILE) exec postgres psql -U postgres -d expense_tracker

db-backup: ## Crear backup de la base de datos
	@echo "💾 Creando backup..."
	if not exist backups mkdir backups
	docker-compose -f $(COMPOSE_FILE) exec postgres pg_dump -U postgres expense_tracker > backups/backup_$(shell powershell -Command "Get-Date -Format 'yyyyMMdd_HHmmss'").sql

# Logs and monitoring
logs: ## Ver logs de todos los servicios
	docker-compose -f $(COMPOSE_FILE) logs -f

logs-api: ## Ver logs del API Gateway
	docker-compose -f $(COMPOSE_FILE) logs -f api-gateway

logs-auth: ## Ver logs del servicio de autenticación
	docker-compose -f $(COMPOSE_FILE) logs -f auth-service

logs-expenses: ## Ver logs del servicio de gastos
	docker-compose -f $(COMPOSE_FILE) logs -f expense-service

logs-reports: ## Ver logs del servicio de reportes
	docker-compose -f $(COMPOSE_FILE) logs -f report-service

logs-frontend: ## Ver logs del frontend
	docker-compose -f $(COMPOSE_FILE) logs -f frontend

# Health checks
health: ## Verificar salud de todos los servicios
	@echo "🏥 Verificando salud de servicios..."
	@echo ""
	@echo "API Gateway:"
	@powershell -Command "try { (Invoke-WebRequest -Uri 'http://localhost:8080/health').Content | ConvertFrom-Json | ConvertTo-Json } catch { Write-Host '❌ API Gateway no responde' }"
	@echo ""
	@echo "Auth Service:"
	@powershell -Command "try { (Invoke-WebRequest -Uri 'http://localhost:8081/health').Content | ConvertFrom-Json | ConvertTo-Json } catch { Write-Host '❌ Auth Service no responde' }"
	@echo ""
	@echo "Expense Service:"
	@powershell -Command "try { (Invoke-WebRequest -Uri 'http://localhost:8082/health').Content | ConvertFrom-Json | ConvertTo-Json } catch { Write-Host '❌ Expense Service no responde' }"
	@echo ""
	@echo "Report Service:"
	@powershell -Command "try { (Invoke-WebRequest -Uri 'http://localhost:8083/health').Content | ConvertFrom-Json | ConvertTo-Json } catch { Write-Host '❌ Report Service no responde' }"

# Development
dev-frontend: ## Desarrollo frontend solamente
	@echo "⚛️ Iniciando desarrollo frontend..."
	cd frontend && npm start

dev-api: ## Desarrollo API Gateway solamente
	@echo "🔧 Iniciando desarrollo API Gateway..."
	cd api-gateway && go run main.go

dev-auth: ## Desarrollo Auth Service solamente
	@echo "☕ Iniciando desarrollo Auth Service..."
	cd auth-service && mvn spring-boot:run

dev-expenses: ## Desarrollo Expense Service solamente
	@echo "🦀 Iniciando desarrollo Expense Service..."
	cd expense-service && cargo run

dev-reports: ## Desarrollo Report Service solamente
	@echo "💎 Iniciando desarrollo Report Service..."
	cd report-service && bundle exec ruby app.rb

# Testing
test: ## Ejecutar todos los tests
	@echo "🧪 Ejecutando tests..."
	$(MAKE) test-frontend
	$(MAKE) test-auth
	$(MAKE) test-expenses
	$(MAKE) test-reports

test-frontend: ## Tests del frontend
	@echo "⚛️ Testing frontend..."
	cd frontend && npm test -- --coverage --watchAll=false

test-auth: ## Tests del servicio de auth
	@echo "☕ Testing auth service..."
	@where mvn >nul 2>&1 && (cd auth-service && mvn test) || echo "⚠️ Maven no instalado - saltando tests de auth"

test-expenses: ## Tests del servicio de gastos
	@echo "🦀 Testing expense service..."
	@where cargo >nul 2>&1 && (cd expense-service && cargo test) || echo "⚠️ Rust/Cargo no instalado - saltando tests de expense"

test-reports: ## Tests del servicio de reportes
	@echo "💎 Testing report service..."
	@where bundle >nul 2>&1 && (cd report-service && bundle exec rspec) || echo "⚠️ Ruby/Bundle no instalado - saltando tests de reports"

# Dependencies with Windows-friendly error handling
install-deps: ## Instalar dependencias de desarrollo
	@echo "📦 Instalando dependencias..."
	$(MAKE) deps-frontend
	$(MAKE) deps-auth
	$(MAKE) deps-expenses
	$(MAKE) deps-reports

deps-frontend: ## Dependencias frontend
	@echo "⚛️ Instalando dependencias frontend..."
	@where npm >nul 2>&1 && (cd frontend && npm install) || echo "❌ Node.js/npm no instalado"

deps-auth: ## Dependencias auth service
	@echo "☕ Instalando dependencias auth service..."
	@where mvn >nul 2>&1 && (cd auth-service && mvn dependency:resolve) || echo "⚠️ Maven no instalado - usar Docker para auth service"

deps-expenses: ## Dependencias expense service
	@echo "🦀 Instalando dependencias expense service..."
	@where cargo >nul 2>&1 && (cd expense-service && cargo build) || echo "⚠️ Rust/Cargo no instalado - usar Docker para expense service"

deps-reports: ## Dependencias report service
	@echo "💎 Instalando dependencias report service..."
	@where bundle >nul 2>&1 && (cd report-service && bundle install) || echo "⚠️ Ruby/Bundle no instalado - usar Docker para report service"

# Utilities
clean: ## Limpiar contenedores y volúmenes
	@echo "🧹 Limpiando..."
	docker-compose -f $(COMPOSE_FILE) down -v --remove-orphans
	docker system prune -f

clean-all: ## Limpiar todo (imágenes incluidas)
	@echo "🧹 Limpieza completa..."
	docker-compose -f $(COMPOSE_FILE) down -v --remove-orphans --rmi all
	docker system prune -af

ps: ## Ver estado de contenedores
	docker-compose -f $(COMPOSE_FILE) ps

top: ## Ver uso de recursos
	docker-compose -f $(COMPOSE_FILE) top

# Quick setup - Windows optimized
setup: ## Setup completo del proyecto
	@echo "🚀 Setup completo de Expense Tracker..."
	@echo "ℹ️ Instalando dependencias disponibles..."
	-$(MAKE) install-deps
	@echo "🔨 Construyendo imágenes Docker..."
	$(MAKE) build
	@echo "🚀 Iniciando servicios..."
	$(MAKE) start
	@echo ""
	@echo "✅ Setup completado!"
	@echo ""
	@echo "🌐 URLs de acceso:"
	@echo "  Frontend:     http://localhost:3000"
	@echo "  API Gateway:  http://localhost:8080"
	@echo "  Auth Service: http://localhost:8081"
	@echo "  Expenses:     http://localhost:8082"
	@echo "  Reports:      http://localhost:8083"
	@echo ""
	@echo "📊 Usuario demo:"
	@echo "  Email:    demo@expensetracker.com"
	@echo "  Password: password123"
	@echo ""
	@echo "⚠️ Nota: Si faltan dependencias, los servicios funcionarán via Docker"

# Docker-only setup (skip local dependencies)
setup-docker: ## Setup usando solo Docker (sin dependencias locales)
	@echo "🐳 Setup completo usando Docker..."
	$(MAKE) build
	$(MAKE) start
	@echo ""
	@echo "✅ Setup Docker completado!"
	@echo "🌐 Todos los servicios corriendo en contenedores"

# Check dependencies
check-deps: ## Verificar dependencias instaladas
	@echo "🔍 Verificando dependencias del sistema..."
	@echo ""
	@echo "Node.js/NPM:"
	@where npm >nul 2>&1 && npm --version || echo "❌ No instalado"
	@echo ""
	@echo "Maven:"
	@where mvn >nul 2>&1 && mvn --version || echo "❌ No instalado"
	@echo ""
	@echo "Rust/Cargo:"
	@where cargo >nul 2>&1 && cargo --version || echo "❌ No instalado"
	@echo ""
	@echo "Ruby/Bundle:"
	@where bundle >nul 2>&1 && bundle --version || echo "❌ No instalado"
	@echo ""
	@echo "Docker:"
	@where docker >nul 2>&1 && docker --version || echo "❌ No instalado"
	@echo ""
	@echo "Docker Compose:"
	@where docker-compose >nul 2>&1 && docker-compose --version || echo "❌ No instalado"

# Installation helpers
install-maven: ## Instalar Maven via Chocolatey
	@echo "☕ Instalando Maven..."
	choco install maven

install-rust: ## Instalar Rust
	@echo "🦀 Instalando Rust..."
	powershell -Command "Invoke-WebRequest -Uri 'https://win.rustup.rs/' -OutFile 'rustup-init.exe'; ./rustup-init.exe"

install-ruby: ## Instalar Ruby via Chocolatey
	@echo "💎 Instalando Ruby..."
	choco install ruby

# Environment management
env-example: ## Crear archivo .env de ejemplo
	@echo "📝 Creando .env.example..."
	@echo # Database > .env.example
	@echo DATABASE_URL=postgresql://postgres:Mjjagkaz012.@localhost:5432/expense_tracker >> .env.example
	@echo POSTGRES_DB=expense_tracker >> .env.example
	@echo POSTGRES_USER=postgres >> .env.example
	@echo POSTGRES_PASSWORD=Mjjagkaz012. >> .env.example
	@echo. >> .env.example
	@echo # Redis >> .env.example
	@echo REDIS_URL=redis://localhost:6379 >> .env.example
	@echo REDIS_HOST=localhost >> .env.example
	@echo REDIS_PORT=6379 >> .env.example
	@echo. >> .env.example
	@echo # JWT >> .env.example
	@echo JWT_SECRET=your-super-secret-jwt-key-change-this-in-production >> .env.example
	@echo JWT_EXPIRATION=24h >> .env.example
	@echo. >> .env.example
	@echo # Services URLs >> .env.example
	@echo AUTH_SERVICE_URL=http://localhost:8081 >> .env.example
	@echo EXPENSE_SERVICE_URL=http://localhost:8082 >> .env.example
	@echo REPORT_SERVICE_URL=http://localhost:8083 >> .env.example
	@echo. >> .env.example
	@echo # Environment >> .env.example
	@echo NODE_ENV=development >> .env.example
	@echo RACK_ENV=development >> .env.example
	@echo RUST_LOG=info >> .env.example
	@echo. >> .env.example
	@echo # Frontend >> .env.example
	@echo REACT_APP_API_URL=http://localhost:8080/api >> .env.example
	@echo "✅ Archivo .env.example creado"

# Development tools
format: ## Formatear código
	@echo "🎨 Formateando código..."
	@where npm >nul 2>&1 && (cd frontend && npm run format) || echo "⚠️ No hay script de formato en frontend"
	@where mvn >nul 2>&1 && (cd auth-service && mvn spotless:apply) || echo "⚠️ Maven no disponible"
	@where cargo >nul 2>&1 && (cd expense-service && cargo fmt) || echo "⚠️ Rust no disponible"
	@where bundle >nul 2>&1 && (cd report-service && bundle exec rubocop -a) || echo "⚠️ Ruby no disponible"

# Monitoring and metrics
stats: ## Estadísticas de Docker
	@echo "📊 Estadísticas del sistema:"
	@echo ""
	docker stats --no-stream --format "table {{.Container}}\t{{.CPUPerc}}\t{{.MemUsage}}\t{{.NetIO}}\t{{.BlockIO}}"

# Database seeds
seed: ## Poblar base de datos con datos de prueba
	@echo "🌱 Poblando base de datos..."
	docker-compose -f $(COMPOSE_FILE) exec postgres psql -U postgres -d expense_tracker -c "INSERT INTO expenses (user_id, amount, category, description, transaction_date) SELECT 1, (random() * 200 + 10)::decimal(10,2), (ARRAY['Alimentación', 'Transporte', 'Entretenimiento', 'Salud', 'Compras'])[floor(random() * 5 + 1)], 'Gasto de prueba ' || generate_series, current_date - (random() * 30)::int FROM generate_series(1, 50);"
	@echo "✅ Base de datos poblada con datos de prueba"

# Quick fixes
fix-npm-audit: ## Arreglar vulnerabilidades de npm
	@echo "🔧 Arreglando vulnerabilidades de npm..."
	cd frontend && npm audit fix

# Real-time monitoring (Windows compatible)
monitor: ## Monitor en tiempo real
	@echo "📈 Monitoreando servicios..."
	@echo "Usa 'make health' y 'make stats' para monitoreo manual"
	@echo "O instala 'watch' con: choco install watch"