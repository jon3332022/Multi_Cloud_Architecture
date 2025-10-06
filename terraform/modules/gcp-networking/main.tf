# ========================================
# GCP Networking Module - VPC and Subnets
# ========================================

locals {
  common_labels = merge(
    var.common_labels,
    {
      module      = "gcp-networking"
      managed_by  = "terraform"
      environment = var.environment
    }
  )
}

# VPC Network
resource "google_compute_network" "main" {
  name                            = "${var.project_name}-${var.environment}-vpc"
  auto_create_subnetworks         = false
  routing_mode                    = "REGIONAL"
  delete_default_routes_on_create = false

  project = var.project_id
}

# Subnets
resource "google_compute_subnetwork" "private" {
  for_each = var.subnets

  name          = "${var.project_name}-${var.environment}-${each.key}"
  ip_cidr_range = each.value.ip_cidr_range
  region        = each.value.region
  network       = google_compute_network.main.id

  private_ip_google_access = true

  secondary_ip_range {
    range_name    = "${each.key}-pods"
    ip_cidr_range = each.value.pods_cidr_range
  }

  secondary_ip_range {
    range_name    = "${each.key}-services"
    ip_cidr_range = each.value.services_cidr_range
  }

  log_config {
    aggregation_interval = "INTERVAL_5_SEC"
    flow_sampling        = 0.5
    metadata             = "INCLUDE_ALL_METADATA"
  }

  project = var.project_id
}

# Cloud Router
resource "google_compute_router" "main" {
  for_each = var.subnets

  name    = "${var.project_name}-${var.environment}-router-${each.value.region}"
  region  = each.value.region
  network = google_compute_network.main.id

  project = var.project_id
}

# Cloud NAT
resource "google_compute_router_nat" "main" {
  for_each = var.enable_nat ? var.subnets : {}

  name                               = "${var.project_name}-${var.environment}-nat-${each.value.region}"
  router                             = google_compute_router.main[each.key].name
  region                             = each.value.region
  nat_ip_allocate_option             = "AUTO_ONLY"
  source_subnetwork_ip_ranges_to_nat = "ALL_SUBNETWORKS_ALL_IP_RANGES"

  log_config {
    enable = true
    filter = "ERRORS_ONLY"
  }

  project = var.project_id
}

# Firewall Rules - Allow Internal
resource "google_compute_firewall" "allow_internal" {
  name    = "${var.project_name}-${var.environment}-allow-internal"
  network = google_compute_network.main.name

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = [for subnet in var.subnets : subnet.ip_cidr_range]

  project = var.project_id
}

# Firewall Rules - Allow SSH from IAP
resource "google_compute_firewall" "allow_iap_ssh" {
  name    = "${var.project_name}-${var.environment}-allow-iap-ssh"
  network = google_compute_network.main.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  # IAP's IP ranges
  source_ranges = ["35.235.240.0/20"]

  project = var.project_id
}

# Firewall Rules - Deny All Egress (optional, for stricter security)
resource "google_compute_firewall" "deny_all_egress" {
  count = var.strict_security ? 1 : 0

  name      = "${var.project_name}-${var.environment}-deny-all-egress"
  network   = google_compute_network.main.name
  direction = "EGRESS"
  priority  = 65534

  deny {
    protocol = "all"
  }

  destination_ranges = ["0.0.0.0/0"]

  project = var.project_id
}

# VPC Peering (for cross-region connectivity if needed)
resource "google_compute_network_peering" "peering" {
  for_each = var.peering_networks

  name         = "${var.project_name}-${var.environment}-peering-${each.key}"
  network      = google_compute_network.main.id
  peer_network = each.value.peer_network_id

  import_custom_routes = each.value.import_custom_routes
  export_custom_routes = each.value.export_custom_routes
}

# Private Service Connection for Google Services
resource "google_compute_global_address" "private_service_connection" {
  count = var.enable_private_service_connection ? 1 : 0

  name          = "${var.project_name}-${var.environment}-private-service-connection"
  purpose       = "VPC_PEERING"
  address_type  = "INTERNAL"
  prefix_length = 16
  network       = google_compute_network.main.id

  project = var.project_id
}

resource "google_service_networking_connection" "private_service_connection" {
  count = var.enable_private_service_connection ? 1 : 0

  network                 = google_compute_network.main.id
  service                 = "servicenetworking.googleapis.com"
  reserved_peering_ranges = [google_compute_global_address.private_service_connection[0].name]
}
