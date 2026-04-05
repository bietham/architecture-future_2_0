# =============================================================================
# terraform.tfvars: «Будущее 2.0» — Значения переменных (Production)
# =============================================================================

# --- Yandex Cloud ---
cloud_id  = "b1g8XXXXXXXXXXXXXXXXX" # Замените на реальный ID облака
folder_id = "b1g8YYYYYYYYYYYYYYYYY" # Замените на реальный ID каталога
zone      = "ru-central1-a"

availability_zones = {
  "a" = "ru-central1-a"
  "b" = "ru-central1-b"
  "d" = "ru-central1-d"
}

# --- Проект ---
project_name = "future20"
environment  = "production"

# --- Сеть ---
network_cidr = "10.0.0.0/8"
admin_cidrs  = ["10.0.0.0/8"] # В продакшене: ограничьте IP-адресами бастион-хоста

# --- SSH ---
ssh_public_key = "ssh-ed25519 AAAA... admin@future20" # Замените на реальный ключ

# --- Домен «Медицина» ---
med_app_count    = 2        # 2 инстанса КИС для HA
med_app_cores    = 4        # 4 vCPU: обработка запросов операторов + API
med_app_memory   = 8        # 8 ГБ: web-приложение, кеш сессий
med_db_preset    = "s2.medium" # 4 vCPU, 16 GB RAM: мед. карты, расписание
med_db_disk_size = 100      # 100 ГБ: операционные данные клиник

# --- Домен «Финтех» ---
fin_app_count    = 3        # 3 инстанса: высокая доступность для банковских операций
fin_app_cores    = 4        # 4 vCPU: Go/Java сервисы, скоринг
fin_app_memory   = 16       # 16 ГБ: JVM требует больше памяти
fin_db_preset    = "s2.medium" # 4 vCPU, 16 GB RAM: транзакционная нагрузка
fin_db_disk_size = 200      # 200 ГБ: история транзакций, кредитный портфель

# --- Домен «ИИ-сервисы» ---
ai_app_count  = 1           # 1 GPU-инстанс для inference (масштабируем по нагрузке)
ai_app_cores  = 8           # 8 vCPU: предобработка данных + inference
ai_app_memory = 48          # 48 ГБ: загрузка ML-моделей в память
ai_gpu_count  = 1           # 1 Tesla V100: inference по снимкам
ai_disk_size  = 200         # 200 ГБ: модели + промежуточные данные

# --- Домен «Корпоративный» ---
corp_app_count    = 2       # 2 инстанса: HR, бухгалтерия, ERP
corp_app_cores    = 2       # 2 vCPU: умеренная нагрузка
corp_app_memory   = 4       # 4 ГБ: внутренние сервисы
corp_db_preset    = "s2.small" # 2 vCPU, 8 GB RAM: справочники, HR-данные
corp_db_disk_size = 50      # 50 ГБ: компактные данные

# --- Портал самообслуживания ---
portal_count  = 2           # 2 инстанса: HA для бизнес-пользователей
portal_cores  = 4           # 4 vCPU: SSR (Next.js), API, кеш
portal_memory = 8           # 8 ГБ: рендеринг дашбордов

# --- Kafka ---
kafka_preset   = "s2.medium" # 4 vCPU, 16 GB RAM на брокер
kafka_disk_size = 100        # 100 ГБ на брокер: 7 дней ретеншн

# --- Диски ---
app_disk_size        = 30   # 30 ГБ: ОС + Docker + образы приложений
monitoring_disk_size = 200  # 200 ГБ: Prometheus TSDB (метрики за 30 дней)

# --- Платформы VM ---
vm_platform_id        = "standard-v3"    # Intel Ice Lake
ai_platform_id        = "gpu-standard-v2" # NVIDIA Tesla V100
default_core_fraction = 100              # 100% гарантированной CPU
