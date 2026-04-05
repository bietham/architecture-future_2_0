# =============================================================================
# Terraform Configuration: «Будущее 2.0» — Облачная инфраструктура (Yandex Cloud)
# =============================================================================
# Описывает целевую инфраструктуру для 4 доменов:
#   - Медицина (клиники)
#   - Финтех (банк)
#   - ИИ-сервисы
#   - Корпоративный (головной офис)
# Плюс общую платформу: Kafka, API Gateway, Cloud DWH, портал, мониторинг
# =============================================================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    yandex = {
      source  = "yandex-cloud/yandex"
      version = "~> 0.130.0"
    }
  }

  backend "s3" {
    endpoints = {
      s3 = "https://storage.yandexcloud.net"
    }
    bucket = "future20-terraform-state"
    key    = "infrastructure/terraform.tfstate"
    region = "ru-central1"

    skip_region_validation      = true
    skip_credentials_validation = true
    skip_requesting_account_id  = true
    skip_s3_checksum            = true
  }
}

provider "yandex" {
  cloud_id  = var.cloud_id
  folder_id = var.folder_id
  zone      = var.zone
}

# =============================================================================
# DATA SOURCES
# =============================================================================

data "yandex_compute_image" "ubuntu" {
  family = "ubuntu-2404-lts"
}

# =============================================================================
# NETWORK — VPC, подсети, NAT Gateway, Security Groups
# =============================================================================
# Управляется Terraform: VPC, подсети, NAT, маршруты, security groups

resource "yandex_vpc_network" "main" {
  name        = "${var.project_name}-network"
  description = "Основная VPC для всех доменов «Будущее 2.0»"
}

# --- Подсети по зонам доступности ---

resource "yandex_vpc_subnet" "platform" {
  for_each = var.availability_zones

  name           = "${var.project_name}-platform-${each.key}"
  zone           = each.value
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [cidrsubnet(var.network_cidr, 4, index(keys(var.availability_zones), each.key))]
  route_table_id = yandex_vpc_route_table.nat.id
  description    = "Подсеть платформенных сервисов (Kafka, API GW, мониторинг) — ${each.key}"
}

resource "yandex_vpc_subnet" "domain_med" {
  for_each = var.availability_zones

  name           = "${var.project_name}-med-${each.key}"
  zone           = each.value
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [cidrsubnet(var.network_cidr, 4, 3 + index(keys(var.availability_zones), each.key))]
  route_table_id = yandex_vpc_route_table.nat.id
  description    = "Подсеть домена Медицина — ${each.key}"
}

resource "yandex_vpc_subnet" "domain_fin" {
  for_each = var.availability_zones

  name           = "${var.project_name}-fin-${each.key}"
  zone           = each.value
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [cidrsubnet(var.network_cidr, 4, 6 + index(keys(var.availability_zones), each.key))]
  route_table_id = yandex_vpc_route_table.nat.id
  description    = "Подсеть домена Финтех — ${each.key}"
}

resource "yandex_vpc_subnet" "domain_ai" {
  for_each = var.availability_zones

  name           = "${var.project_name}-ai-${each.key}"
  zone           = each.value
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [cidrsubnet(var.network_cidr, 4, 9 + index(keys(var.availability_zones), each.key))]
  route_table_id = yandex_vpc_route_table.nat.id
  description    = "Подсеть домена ИИ-сервисы — ${each.key}"
}

resource "yandex_vpc_subnet" "domain_corp" {
  for_each = var.availability_zones

  name           = "${var.project_name}-corp-${each.key}"
  zone           = each.value
  network_id     = yandex_vpc_network.main.id
  v4_cidr_blocks = [cidrsubnet(var.network_cidr, 4, 12 + index(keys(var.availability_zones), each.key))]
  route_table_id = yandex_vpc_route_table.nat.id
  description    = "Подсеть домена Корпоративный — ${each.key}"
}

# --- NAT Gateway (для доступа в интернет из приватных подсетей) ---

resource "yandex_vpc_gateway" "nat" {
  name = "${var.project_name}-nat-gw"
  shared_egress_gateway {}
}

resource "yandex_vpc_route_table" "nat" {
  name       = "${var.project_name}-nat-routes"
  network_id = yandex_vpc_network.main.id

  static_route {
    destination_prefix = "0.0.0.0/0"
    gateway_id         = yandex_vpc_gateway.nat.id
  }
}

# --- Security Groups ---

resource "yandex_vpc_security_group" "platform_sg" {
  name        = "${var.project_name}-platform-sg"
  network_id  = yandex_vpc_network.main.id
  description = "Платформенные сервисы: Kafka, API GW, мониторинг"

  ingress {
    description    = "Kafka из внутренней сети"
    protocol       = "TCP"
    port           = 9092
    v4_cidr_blocks = [var.network_cidr]
  }

  ingress {
    description    = "API Gateway HTTPS"
    protocol       = "TCP"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    description    = "Grafana UI"
    protocol       = "TCP"
    port           = 3000
    v4_cidr_blocks = [var.network_cidr]
  }

  ingress {
    description    = "Prometheus"
    protocol       = "TCP"
    port           = 9090
    v4_cidr_blocks = [var.network_cidr]
  }

  ingress {
    description    = "SSH (бастион)"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = var.admin_cidrs
  }

  egress {
    description    = "Весь исходящий трафик"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "domain_sg" {
  name        = "${var.project_name}-domain-sg"
  network_id  = yandex_vpc_network.main.id
  description = "Доменные сервисы: приложения, БД"

  ingress {
    description    = "HTTP из внутренней сети"
    protocol       = "TCP"
    port           = 8080
    v4_cidr_blocks = [var.network_cidr]
  }

  ingress {
    description    = "PostgreSQL из внутренней сети"
    protocol       = "TCP"
    port           = 6432
    v4_cidr_blocks = [var.network_cidr]
  }

  ingress {
    description    = "SSH (бастион)"
    protocol       = "TCP"
    port           = 22
    v4_cidr_blocks = var.admin_cidrs
  }

  egress {
    description    = "Весь исходящий трафик"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "yandex_vpc_security_group" "db_sg" {
  name        = "${var.project_name}-db-sg"
  network_id  = yandex_vpc_network.main.id
  description = "Управляемые БД: только внутренний доступ"

  ingress {
    description    = "PostgreSQL из внутренней сети"
    protocol       = "TCP"
    port           = 6432
    v4_cidr_blocks = [var.network_cidr]
  }

  egress {
    description    = "Исходящий трафик"
    protocol       = "ANY"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# =============================================================================
# COMPUTE — Виртуальные машины доменных сервисов
# =============================================================================
# Управляется Terraform: все VM, диски, сетевые интерфейсы

# --- Домен «Медицина»: КИС (клиническая информационная система) ---

resource "yandex_compute_instance" "med_app" {
  count = var.med_app_count

  name        = "${var.project_name}-med-app-${count.index + 1}"
  platform_id = var.vm_platform_id
  zone        = var.availability_zones[keys(var.availability_zones)[count.index % length(var.availability_zones)]]
  hostname    = "med-app-${count.index + 1}"
  description = "КИС (клиническая информационная система) — инстанс ${count.index + 1}"

  resources {
    cores         = var.med_app_cores
    memory        = var.med_app_memory
    core_fraction = var.default_core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.app_disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.domain_med[keys(var.availability_zones)[count.index % length(var.availability_zones)]].id
    security_group_ids = [yandex_vpc_security_group.domain_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - docker-compose
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    domain      = "medicine"
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Домен «Финтех»: финансовые сервисы ---

resource "yandex_compute_instance" "fin_app" {
  count = var.fin_app_count

  name        = "${var.project_name}-fin-app-${count.index + 1}"
  platform_id = var.vm_platform_id
  zone        = var.availability_zones[keys(var.availability_zones)[count.index % length(var.availability_zones)]]
  hostname    = "fin-app-${count.index + 1}"
  description = "Финтех-сервисы (Golang + Java) — инстанс ${count.index + 1}"

  resources {
    cores         = var.fin_app_cores
    memory        = var.fin_app_memory
    core_fraction = 100 # финтех требует гарантированную производительность
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.app_disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.domain_fin[keys(var.availability_zones)[count.index % length(var.availability_zones)]].id
    security_group_ids = [yandex_vpc_security_group.domain_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - docker-compose
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    domain      = "fintech"
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Домен «ИИ»: ML-сервисы ---

resource "yandex_compute_instance" "ai_app" {
  count = var.ai_app_count

  name        = "${var.project_name}-ai-app-${count.index + 1}"
  platform_id = var.ai_platform_id # GPU-платформа для inference
  zone        = var.zone
  hostname    = "ai-app-${count.index + 1}"
  description = "ИИ-сервисы диагностики (Python/ML) — инстанс ${count.index + 1}"

  resources {
    cores         = var.ai_app_cores
    memory        = var.ai_app_memory
    core_fraction = 100
    gpus          = var.ai_gpu_count
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.ai_disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.domain_ai[keys(var.availability_zones)[0]].id
    security_group_ids = [yandex_vpc_security_group.domain_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - nvidia-container-toolkit
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    domain      = "ai"
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Домен «Корпоративный»: внутренние сервисы ---

resource "yandex_compute_instance" "corp_app" {
  count = var.corp_app_count

  name        = "${var.project_name}-corp-app-${count.index + 1}"
  platform_id = var.vm_platform_id
  zone        = var.availability_zones[keys(var.availability_zones)[count.index % length(var.availability_zones)]]
  hostname    = "corp-app-${count.index + 1}"
  description = "Корпоративные сервисы (HR, бухгалтерия, ERP) — инстанс ${count.index + 1}"

  resources {
    cores         = var.corp_app_cores
    memory        = var.corp_app_memory
    core_fraction = var.default_core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.app_disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.domain_corp[keys(var.availability_zones)[count.index % length(var.availability_zones)]].id
    security_group_ids = [yandex_vpc_security_group.domain_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - docker-compose
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    domain      = "corporate"
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Платформа: портал самообслуживания ---

resource "yandex_compute_instance" "portal" {
  count = var.portal_count

  name        = "${var.project_name}-portal-${count.index + 1}"
  platform_id = var.vm_platform_id
  zone        = var.availability_zones[keys(var.availability_zones)[count.index % length(var.availability_zones)]]
  hostname    = "portal-${count.index + 1}"
  description = "Портал самообслуживания (витрина данных) — инстанс ${count.index + 1}"

  resources {
    cores         = var.portal_cores
    memory        = var.portal_memory
    core_fraction = var.default_core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = var.app_disk_size
      type     = "network-ssd"
    }
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.platform[keys(var.availability_zones)[count.index % length(var.availability_zones)]].id
    nat                = true # публичный доступ к порталу
    security_group_ids = [yandex_vpc_security_group.platform_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - docker-compose
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    component   = "portal"
    environment = var.environment
    managed_by  = "terraform"
  }
}

# --- Платформа: мониторинг (Grafana + Prometheus) ---

resource "yandex_compute_instance" "monitoring" {
  name        = "${var.project_name}-monitoring"
  platform_id = var.vm_platform_id
  zone        = var.zone
  hostname    = "monitoring"
  description = "Стек мониторинга: Grafana + Prometheus + Alertmanager"

  resources {
    cores         = 4
    memory        = 8
    core_fraction = var.default_core_fraction
  }

  boot_disk {
    initialize_params {
      image_id = data.yandex_compute_image.ubuntu.id
      size     = 50
      type     = "network-ssd"
    }
  }

  secondary_disk {
    disk_id     = yandex_compute_disk.monitoring_data.id
    auto_delete = false
    device_name = "monitoring-data"
  }

  network_interface {
    subnet_id          = yandex_vpc_subnet.platform[keys(var.availability_zones)[0]].id
    security_group_ids = [yandex_vpc_security_group.platform_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    user-data = <<-EOT
      #cloud-config
      packages:
        - docker.io
        - docker-compose
      runcmd:
        - systemctl enable docker
        - systemctl start docker
    EOT
  }

  labels = {
    component   = "monitoring"
    environment = var.environment
    managed_by  = "terraform"
  }
}

resource "yandex_compute_disk" "monitoring_data" {
  name        = "${var.project_name}-monitoring-data"
  zone        = var.zone
  size        = var.monitoring_disk_size
  type        = "network-hdd"
  description = "Персистентный диск для хранения метрик Prometheus"

  labels = {
    component  = "monitoring"
    managed_by = "terraform"
  }
}

# =============================================================================
# MANAGED DATABASES — PostgreSQL для доменов
# =============================================================================
# Управляется Terraform: Managed PostgreSQL кластеры

resource "yandex_mdb_postgresql_cluster" "med_db" {
  name        = "${var.project_name}-med-pg"
  environment = upper(var.environment)
  network_id  = yandex_vpc_network.main.id
  description = "PostgreSQL для домена Медицина (мед. карты, расписание, инвентаризация)"

  config {
    version = "16"
    resources {
      resource_preset_id = var.med_db_preset
      disk_type_id       = "network-ssd"
      disk_size          = var.med_db_disk_size
    }
    postgresql_config = {
      max_connections = 200
    }
  }

  dynamic "host" {
    for_each = var.availability_zones
    content {
      zone             = host.value
      subnet_id        = yandex_vpc_subnet.domain_med[host.key].id
      assign_public_ip = false
    }
  }

  security_group_ids = [yandex_vpc_security_group.db_sg.id]

  labels = {
    domain     = "medicine"
    managed_by = "terraform"
  }
}

resource "yandex_mdb_postgresql_cluster" "fin_db" {
  name        = "${var.project_name}-fin-pg"
  environment = upper(var.environment)
  network_id  = yandex_vpc_network.main.id
  description = "PostgreSQL для домена Финтех (транзакции, кредиты, счета)"

  config {
    version = "16"
    resources {
      resource_preset_id = var.fin_db_preset
      disk_type_id       = "network-ssd"
      disk_size          = var.fin_db_disk_size
    }
    postgresql_config = {
      max_connections                = 400
      log_min_duration_statement     = 500 # логируем медленные запросы > 500ms
    }
  }

  dynamic "host" {
    for_each = var.availability_zones
    content {
      zone             = host.value
      subnet_id        = yandex_vpc_subnet.domain_fin[host.key].id
      assign_public_ip = false
    }
  }

  security_group_ids = [yandex_vpc_security_group.db_sg.id]

  labels = {
    domain     = "fintech"
    managed_by = "terraform"
  }
}

resource "yandex_mdb_postgresql_cluster" "corp_db" {
  name        = "${var.project_name}-corp-pg"
  environment = upper(var.environment)
  network_id  = yandex_vpc_network.main.id
  description = "PostgreSQL для домена Корпоративный (HR, бухгалтерия, ERP)"

  config {
    version = "16"
    resources {
      resource_preset_id = var.corp_db_preset
      disk_type_id       = "network-ssd"
      disk_size          = var.corp_db_disk_size
    }
    postgresql_config = {
      max_connections = 100
    }
  }

  dynamic "host" {
    for_each = var.availability_zones
    content {
      zone             = host.value
      subnet_id        = yandex_vpc_subnet.domain_corp[host.key].id
      assign_public_ip = false
    }
  }

  security_group_ids = [yandex_vpc_security_group.db_sg.id]

  labels = {
    domain     = "corporate"
    managed_by = "terraform"
  }
}

# =============================================================================
# MANAGED KAFKA — Шина событий
# =============================================================================
# Управляется Terraform: Managed Kafka кластер

resource "yandex_mdb_kafka_cluster" "event_bus" {
  name        = "${var.project_name}-kafka"
  environment = upper(var.environment)
  network_id  = yandex_vpc_network.main.id
  description = "Kafka — шина событий между доменами, CDC из Legacy DWH"

  config {
    version = "3.6"
    zones   = values(var.availability_zones)

    kafka {
      resources {
        resource_preset_id = var.kafka_preset
        disk_type_id       = "network-ssd"
        disk_size          = var.kafka_disk_size
      }
      kafka_config {
        log_retention_hours = 168 # 7 дней хранения
        num_partitions      = 12
      }
    }

    zookeeper {
      resources {
        resource_preset_id = "s2.micro"
        disk_type_id       = "network-ssd"
        disk_size          = 20
      }
    }
  }

  security_group_ids = [yandex_vpc_security_group.platform_sg.id]

  dynamic "host" {
    for_each = var.availability_zones
    content {
      type      = "KAFKA"
      zone      = host.value
      subnet_id = yandex_vpc_subnet.platform[host.key].id
    }
  }

  dynamic "host" {
    for_each = var.availability_zones
    content {
      type      = "ZOOKEEPER"
      zone      = host.value
      subnet_id = yandex_vpc_subnet.platform[host.key].id
    }
  }

  labels = {
    component  = "event-bus"
    managed_by = "terraform"
  }
}

# --- Kafka Topics ---

resource "yandex_mdb_kafka_topic" "domain_events" {
  for_each = toset(["med-events", "fin-events", "ai-events", "corp-events", "cdc-legacy"])

  cluster_id         = yandex_mdb_kafka_cluster.event_bus.id
  name               = each.key
  partitions         = each.key == "cdc-legacy" ? 24 : 12
  replication_factor = min(3, length(var.availability_zones))

  topic_config {
    retention_ms = each.key == "cdc-legacy" ? 259200000 : 604800000 # CDC: 3 дня, остальные: 7 дней
  }
}

# =============================================================================
# OBJECT STORAGE — Data Lake (медицинские снимки, DICOM)
# =============================================================================
# Управляется Terraform: бакеты S3

resource "yandex_storage_bucket" "med_datalake" {
  bucket        = "${var.project_name}-med-datalake"
  acl           = "private"
  force_destroy = false

  versioning {
    enabled = true
  }

  lifecycle_rule {
    id      = "archive-old-data"
    enabled = true

    transition {
      days          = 90
      storage_class = "COLD"
    }

    transition {
      days          = 365
      storage_class = "ICE"
    }
  }

  server_side_encryption_configuration {
    rule {
      apply_server_side_encryption_by_default {
        sse_algorithm = "aws:kms"
      }
    }
  }

  tags = {
    domain     = "medicine"
    managed_by = "terraform"
  }
}

resource "yandex_storage_bucket" "analytics_exports" {
  bucket        = "${var.project_name}-analytics-exports"
  acl           = "private"
  force_destroy = false

  versioning {
    enabled = false
  }

  lifecycle_rule {
    id      = "cleanup-temp"
    enabled = true

    expiration {
      days = 30
    }

    filter {
      prefix = "tmp/"
    }
  }

  tags = {
    component  = "analytics"
    managed_by = "terraform"
  }
}

# =============================================================================
# APPLICATION LOAD BALANCER — Точка входа для портала и API Gateway
# =============================================================================
# Управляется Terraform: ALB, target groups, health checks

resource "yandex_alb_target_group" "portal_tg" {
  name = "${var.project_name}-portal-tg"

  dynamic "target" {
    for_each = yandex_compute_instance.portal
    content {
      ip_address = target.value.network_interface[0].ip_address
      subnet_id  = target.value.network_interface[0].subnet_id
    }
  }
}

resource "yandex_alb_backend_group" "portal_bg" {
  name = "${var.project_name}-portal-bg"

  http_backend {
    name             = "portal-backend"
    port             = 8080
    target_group_ids = [yandex_alb_target_group.portal_tg.id]

    healthcheck {
      timeout  = "5s"
      interval = "10s"
      http_healthcheck {
        path = "/health"
      }
    }
  }
}

resource "yandex_alb_http_router" "portal_router" {
  name = "${var.project_name}-portal-router"
}

resource "yandex_alb_virtual_host" "portal_vh" {
  name           = "${var.project_name}-portal-vh"
  http_router_id = yandex_alb_http_router.portal_router.id

  route {
    name = "main-route"
    http_route {
      http_route_action {
        backend_group_id = yandex_alb_backend_group.portal_bg.id
      }
    }
  }
}

resource "yandex_alb_load_balancer" "portal_alb" {
  name               = "${var.project_name}-portal-alb"
  network_id         = yandex_vpc_network.main.id
  security_group_ids = [yandex_vpc_security_group.platform_sg.id]

  allocation_policy {
    dynamic "location" {
      for_each = var.availability_zones
      content {
        zone_id   = location.value
        subnet_id = yandex_vpc_subnet.platform[location.key].id
      }
    }
  }

  listener {
    name = "https-listener"
    endpoint {
      address {
        external_ipv4_address {}
      }
      ports = [443]
    }
    http {
      handler {
        http_router_id = yandex_alb_http_router.portal_router.id
      }
    }
  }

  labels = {
    component  = "portal"
    managed_by = "terraform"
  }
}

# =============================================================================
# DNS — Внутренняя зона для сервис-дискавери
# =============================================================================

resource "yandex_dns_zone" "internal" {
  name             = "${var.project_name}-internal-zone"
  zone             = "future20.internal."
  public           = false
  private_networks = [yandex_vpc_network.main.id]
  description      = "Внутренняя DNS-зона для сервис-дискавери между доменами"
}

resource "yandex_dns_recordset" "kafka" {
  zone_id = yandex_dns_zone.internal.id
  name    = "kafka.future20.internal."
  type    = "A"
  ttl     = 300
  data    = [for h in yandex_mdb_kafka_cluster.event_bus.host : h.name]
}
