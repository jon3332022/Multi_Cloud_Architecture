# ========================================
# GCP Networking Module - Outputs
# ========================================

output "network_id" {
  description = "ID of the VPC network"
  value       = google_compute_network.main.id
}

output "network_name" {
  description = "Name of the VPC network"
  value       = google_compute_network.main.name
}

output "network_self_link" {
  description = "Self link of the VPC network"
  value       = google_compute_network.main.self_link
}

output "subnet_ids" {
  description = "Map of subnet IDs"
  value = {
    for k, v in google_compute_subnetwork.private : k => v.id
  }
}

output "subnet_self_links" {
  description = "Map of subnet self links"
  value = {
    for k, v in google_compute_subnetwork.private : k => v.self_link
  }
}

output "subnet_cidr_ranges" {
  description = "Map of subnet CIDR ranges"
  value = {
    for k, v in google_compute_subnetwork.private : k => {
      primary  = v.ip_cidr_range
      pods     = v.secondary_ip_range[0].ip_cidr_range
      services = v.secondary_ip_range[1].ip_cidr_range
    }
  }
}

output "router_ids" {
  description = "Map of Cloud Router IDs"
  value = {
    for k, v in google_compute_router.main : k => v.id
  }
}

output "nat_ips" {
  description = "NAT IP addresses (auto-allocated)"
  value = {
    for k, v in google_compute_router_nat.main : k => "Auto-allocated"
  }
}
