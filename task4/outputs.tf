# =============================================================================
# Outputs: «Будущее 2.0» — Ключевые параметры инфраструктуры
# =============================================================================

# --- Сеть ---

output "network_id" {
  description = "ID основной VPC"
  value       = yandex_vpc_network.main.id
}

output "nat_gateway_id" {
  description = "ID NAT Gateway для исходящего трафика"
  value       = yandex_vpc_gateway.nat.id
}

output "subnet_ids" {
  description = "ID подсетей по доменам и зонам доступности"
  value = {
    platform = { for k, v in yandex_vpc_subnet.platform : k => v.id }
    medicine = { for k, v in yandex_vpc_subnet.domain_med : k => v.id }
    fintech  = { for k, v in yandex_vpc_subnet.domain_fin : k => v.id }
    ai       = { for k, v in yandex_vpc_subnet.domain_ai : k => v.id }
    corp     = { for k, v in yandex_vpc_subnet.domain_corp : k => v.id }
  }
}

# --- Compute: IP-адреса VM ---

output "med_app_ips" {
  description = "Внутренние IP-адреса инстансов КИС (домен Медицина)"
  value       = [for vm in yandex_compute_instance.med_app : vm.network_interface[0].ip_address]
}

output "fin_app_ips" {
  description = "Внутренние IP-адреса инстансов финтех-сервисов"
  value       = [for vm in yandex_compute_instance.fin_app : vm.network_interface[0].ip_address]
}

output "ai_app_ips" {
  description = "Внутренние IP-адреса инстансов ИИ-сервисов"
  value       = [for vm in yandex_compute_instance.ai_app : vm.network_interface[0].ip_address]
}

output "corp_app_ips" {
  description = "Внутренние IP-адреса инстансов корпоративных сервисов"
  value       = [for vm in yandex_compute_instance.corp_app : vm.network_interface[0].ip_address]
}

output "portal_ips" {
  description = "Внутренние IP-адреса инстансов портала"
  value       = [for vm in yandex_compute_instance.portal : vm.network_interface[0].ip_address]
}

output "portal_public_ips" {
  description = "Публичные IP-адреса инстансов портала (для прямого доступа)"
  value       = [for vm in yandex_compute_instance.portal : vm.network_interface[0].nat_ip_address]
}

output "monitoring_ip" {
  description = "Внутренний IP-адрес сервера мониторинга (Grafana: порт 3000)"
  value       = yandex_compute_instance.monitoring.network_interface[0].ip_address
}

# --- Managed PostgreSQL ---

output "med_db_hosts" {
  description = "Хосты PostgreSQL кластера домена Медицина"
  value       = [for h in yandex_mdb_postgresql_cluster.med_db.host : h.fqdn]
}

output "fin_db_hosts" {
  description = "Хосты PostgreSQL кластера домена Финтех"
  value       = [for h in yandex_mdb_postgresql_cluster.fin_db.host : h.fqdn]
}

output "corp_db_hosts" {
  description = "Хосты PostgreSQL кластера домена Корпоративный"
  value       = [for h in yandex_mdb_postgresql_cluster.corp_db.host : h.fqdn]
}

# --- Managed Kafka ---

output "kafka_cluster_id" {
  description = "ID Kafka-кластера"
  value       = yandex_mdb_kafka_cluster.event_bus.id
}

output "kafka_hosts" {
  description = "Хосты Kafka-брокеров"
  value       = [for h in yandex_mdb_kafka_cluster.event_bus.host : h.name if h.role == "KAFKA"]
}

# --- Object Storage ---

output "med_datalake_bucket" {
  description = "Имя бакета медицинского Data Lake"
  value       = yandex_storage_bucket.med_datalake.bucket
}

output "analytics_exports_bucket" {
  description = "Имя бакета для экспорта аналитики"
  value       = yandex_storage_bucket.analytics_exports.bucket
}

# --- Load Balancer ---

output "portal_alb_address" {
  description = "Адрес ALB для портала самообслуживания"
  value       = [for l in yandex_alb_load_balancer.portal_alb.listener : l.endpoint[0].address[0].external_ipv4_address]
}

# --- DNS ---

output "internal_dns_zone" {
  description = "Внутренняя DNS-зона для сервис-дискавери"
  value       = yandex_dns_zone.internal.zone
}

# --- Сводка ресурсов ---

output "infrastructure_summary" {
  description = "Сводка по развёрнутой инфраструктуре"
  value = {
    total_vms = (
      var.med_app_count +
      var.fin_app_count +
      var.ai_app_count +
      var.corp_app_count +
      var.portal_count +
      1 # monitoring
    )
    managed_pg_clusters = 3
    managed_kafka       = 1
    s3_buckets          = 2
    availability_zones  = length(var.availability_zones)
    nat_gateway         = true
    load_balancer       = true
  }
}
