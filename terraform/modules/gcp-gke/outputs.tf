# ========================================
# GCP GKE Module - Outputs
# ========================================

output "cluster_id" {
  description = "ID of the GKE cluster"
  value       = google_container_cluster.main.id
}

output "cluster_name" {
  description = "Name of the GKE cluster"
  value       = google_container_cluster.main.name
}

output "cluster_endpoint" {
  description = "Endpoint for GKE control plane"
  value       = google_container_cluster.main.endpoint
  sensitive   = true
}

output "cluster_ca_certificate" {
  description = "Base64 encoded CA certificate"
  value       = google_container_cluster.main.master_auth[0].cluster_ca_certificate
  sensitive   = true
}

output "cluster_location" {
  description = "Location of the cluster"
  value       = google_container_cluster.main.location
}

output "cluster_region" {
  description = "Region of the cluster"
  value       = var.region
}

output "cluster_self_link" {
  description = "Self link of the cluster"
  value       = google_container_cluster.main.self_link
}

output "node_pools" {
  description = "Map of node pools created"
  value = {
    for k, v in google_container_node_pool.pools : k => {
      id       = v.id
      name     = v.name
      location = v.location
    }
  }
}

output "kubeconfig_command" {
  description = "Command to update kubeconfig"
  value       = "gcloud container clusters get-credentials ${google_container_cluster.main.name} --region ${var.region} --project ${var.project_id}"
}

output "workload_identity_pool" {
  description = "Workload identity pool"
  value       = "${var.project_id}.svc.id.goog"
}
