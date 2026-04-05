# =============================================================================
# Variables: «Будущее 2.0» — Облачная инфраструктура
# =============================================================================

# --- Yandex Cloud ---

variable "cloud_id" {
  type        = string
  description = "ID облака Yandex Cloud"
}

variable "folder_id" {
  type        = string
  description = "ID каталога (folder) в Yandex Cloud"
}

variable "zone" {
  type        = string
  description = "Зона доступности по умолчанию"
  default     = "ru-central1-a"
}

variable "availability_zones" {
  type        = map(string)
  description = "Зоны доступности для высокой доступности (имя -> zone_id)"
  default = {
    "a" = "ru-central1-a"
    "b" = "ru-central1-b"
    "d" = "ru-central1-d"
  }
}

# --- Проект ---

variable "project_name" {
  type        = string
  description = "Имя проекта (используется как префикс для всех ресурсов)"
  default     = "future20"
}

variable "environment" {
  type        = string
  description = "Среда: production, staging, development"
  default     = "production"

  validation {
    condition     = contains(["production", "staging", "development"], var.environment)
    error_message = "Допустимые значения: production, staging, development"
  }
}

# --- Сеть ---

variable "network_cidr" {
  type        = string
  description = "CIDR-блок для основной VPC"
  default     = "10.0.0.0/8"
}

variable "admin_cidrs" {
  type        = list(string)
  description = "CIDR-блоки, с которых разрешён SSH-доступ (бастион)"
  default     = ["10.0.0.0/8"]
}

# --- SSH ---

variable "ssh_public_key" {
  type        = string
  description = "Публичный SSH-ключ для доступа к VM"
  sensitive   = true
}

# --- Платформы VM ---

variable "vm_platform_id" {
  type        = string
  description = "Платформа для стандартных VM (Intel Ice Lake)"
  default     = "standard-v3"
}

variable "ai_platform_id" {
  type        = string
  description = "Платформа для GPU-VM (ИИ-сервисы)"
  default     = "gpu-standard-v2"
}

variable "default_core_fraction" {
  type        = number
  description = "Гарантированная доля CPU (%) для стандартных VM. 100 = полная, 50 = burst"
  default     = 100
}

# --- Домен «Медицина» ---

variable "med_app_count" {
  type        = number
  description = "Количество инстансов КИС (клиническая информационная система)"
  default     = 2
}

variable "med_app_cores" {
  type        = number
  description = "Количество vCPU для инстанса КИС"
  default     = 4
}

variable "med_app_memory" {
  type        = number
  description = "Объём RAM (ГБ) для инстанса КИС"
  default     = 8
}

variable "med_db_preset" {
  type        = string
  description = "Preset для Managed PostgreSQL (домен Медицина)"
  default     = "s2.medium"
}

variable "med_db_disk_size" {
  type        = number
  description = "Размер диска PostgreSQL (ГБ) для домена Медицина"
  default     = 100
}

# --- Домен «Финтех» ---

variable "fin_app_count" {
  type        = number
  description = "Количество инстансов финтех-сервисов"
  default     = 3
}

variable "fin_app_cores" {
  type        = number
  description = "Количество vCPU для инстанса финтех-сервисов"
  default     = 4
}

variable "fin_app_memory" {
  type        = number
  description = "Объём RAM (ГБ) для инстанса финтех-сервисов"
  default     = 16
}

variable "fin_db_preset" {
  type        = string
  description = "Preset для Managed PostgreSQL (домен Финтех)"
  default     = "s2.medium"
}

variable "fin_db_disk_size" {
  type        = number
  description = "Размер диска PostgreSQL (ГБ) для домена Финтех"
  default     = 200
}

# --- Домен «ИИ-сервисы» ---

variable "ai_app_count" {
  type        = number
  description = "Количество инстансов ИИ-сервисов (с GPU)"
  default     = 1
}

variable "ai_app_cores" {
  type        = number
  description = "Количество vCPU для инстанса ИИ"
  default     = 8
}

variable "ai_app_memory" {
  type        = number
  description = "Объём RAM (ГБ) для инстанса ИИ"
  default     = 48
}

variable "ai_gpu_count" {
  type        = number
  description = "Количество GPU для инстанса ИИ (Tesla V100)"
  default     = 1
}

variable "ai_disk_size" {
  type        = number
  description = "Размер диска (ГБ) для инстанса ИИ (модели + данные)"
  default     = 200
}

# --- Домен «Корпоративный» ---

variable "corp_app_count" {
  type        = number
  description = "Количество инстансов корпоративных сервисов"
  default     = 2
}

variable "corp_app_cores" {
  type        = number
  description = "Количество vCPU для инстанса корпоративных сервисов"
  default     = 2
}

variable "corp_app_memory" {
  type        = number
  description = "Объём RAM (ГБ) для инстанса корпоративных сервисов"
  default     = 4
}

variable "corp_db_preset" {
  type        = string
  description = "Preset для Managed PostgreSQL (домен Корпоративный)"
  default     = "s2.small"
}

variable "corp_db_disk_size" {
  type        = number
  description = "Размер диска PostgreSQL (ГБ) для домена Корпоративный"
  default     = 50
}

# --- Портал самообслуживания ---

variable "portal_count" {
  type        = number
  description = "Количество инстансов портала самообслуживания"
  default     = 2
}

variable "portal_cores" {
  type        = number
  description = "Количество vCPU для инстанса портала"
  default     = 4
}

variable "portal_memory" {
  type        = number
  description = "Объём RAM (ГБ) для инстанса портала"
  default     = 8
}

# --- Kafka ---

variable "kafka_preset" {
  type        = string
  description = "Preset для Managed Kafka брокеров"
  default     = "s2.medium"
}

variable "kafka_disk_size" {
  type        = number
  description = "Размер диска (ГБ) для каждого Kafka-брокера"
  default     = 100
}

# --- Диски ---

variable "app_disk_size" {
  type        = number
  description = "Размер загрузочного диска (ГБ) для стандартных VM"
  default     = 30
}

variable "monitoring_disk_size" {
  type        = number
  description = "Размер диска (ГБ) для хранения метрик Prometheus"
  default     = 200
}
