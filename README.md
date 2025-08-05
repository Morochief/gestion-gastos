💰 Expense Tracker - Sistema Multi-Tecnología
Un sistema completo de gestión de gastos personales construido con múltiples tecnologías modernas en arquitectura de microservicios.
Frontend (React/TypeScript) → API Gateway (Go) → Microservicios
                                    ↓
                ┌─────────────────────┼─────────────────────┐
                │                     │                     │
        Auth Service          Expense Service      Report Service
       (Java/Spring)         (Rust/Actix)        (Ruby/Sinatra)
                │                     │                     │
                └─────────────────────┼─────────────────────┘
                                      ↓
                            PostgreSQL + Redis

🎯 Tecnologías Utilizadas

Frontend: React.js con TypeScript, Tailwind CSS
API Gateway: Go con Fiber framework
Auth Service: Java Spring Boot + JWT
Expense Service: Rust con Actix-Web
Report Service: Ruby con Sinatra
Base de Datos: PostgreSQL
Cache: Redis
Containerización: Docker & Docker Compose

✨ Características
💳 Gestión de Gastos

✅ Registro de gastos diarios
✅ Categorización automática e inteligente
✅ Gastos recurrentes (diario, semanal, mensual, anual)
✅ Múltiples métodos de pago
✅ Etiquetas personalizadas
✅ Ubicación y notas
✅ Adjuntar recibos

💰 Gestión de Ingresos

✅ Registro de ingresos múltiples fuentes
✅ Salario principal y trabajos extra
✅ Ingresos por inversiones
✅ Ingresos recurrentes
✅ Clasificación de ingresos deducibles

📊 Dashboard y Análisis

✅ Dashboard en tiempo real
✅ Gráficos de tendencias
✅ Análisis por categorías
✅ Comparación presupuesto vs gastos reales
✅ Predicciones y recomendaciones

🎯 Presupuestos y Metas

✅ Presupuestos por categoría
✅ Metas de ahorro
✅ Alertas de presupuesto
✅ Seguimiento de objetivos financieros

📈 Reportes Avanzados

✅ Reportes mensuales y anuales
✅ Análisis de patrones de gasto
✅ Exportación a PDF y Excel
✅ Estadísticas avanzadas

🚀 Inicio Rápido
Prerrequisitos

Docker y Docker Compose
Git
Make (opcional, para comandos simplificados)

# 1. Clonar el repositorio
git clone https://github.com/tu-usuario/expense-tracker.git
cd expense-tracker

# 2. Setup completo (una sola línea)
make setup

# 3. ¡Listo! Acceder a la aplicación
# Frontend: http://localhost:3000
# API: http://localhost:8080

Email: demo@expensetracker.com
Password: password123

🛠️ Comandos Útiles
# Gestión de servicios
make start           # Iniciar todos los servicios
make stop            # Detener todos los servicios
make restart         # Reiniciar todos los servicios
make logs            # Ver logs de todos los servicios

# Desarrollo
make dev-frontend    # Desarrollo solo frontend
make dev-api        # Desarrollo solo API Gateway
make dev-auth       # Desarrollo solo Auth Service
make dev-expenses   # Desarrollo solo Expense Service
make dev-reports    # Desarrollo solo Report Service

# Base de datos
make db-reset       # Resetear base de datos
make db-shell       # Conectar a PostgreSQL
make db-backup      # Crear backup
make seed           # Poblar con datos de prueba

# Monitoreo
make health         # Verificar salud de servicios
make stats          # Estadísticas de Docker
make monitor        # Monitor en tiempo real

# Testing
make test           # Ejecutar todos los tests
make test-frontend  # Tests del frontend
make test-auth      # Tests del auth service
make test-expenses  # Tests del expense service
make test-reports   # Tests del report service

# Utilidades
make clean          # Limpiar contenedores
make clean-all      # Limpiar todo
make format         # Formatear código
make lint          # Ejecutar linters

