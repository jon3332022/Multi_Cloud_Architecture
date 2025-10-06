# ========================================
# GCP GKE Module - Kubernetes Cluster
# ========================================

locals {
  common_labels = merge(
    var.common_labels,
    {
      module      = "gcp-gke"
      managed_by  = "terraform"
      environment = var.environment
    }
  )
}

# GKE Cluster
resource "google_container_cluster" "main" {
  name     = var.cluster_name
  location = var.regional ? var.region : var.zone

  # Regional clusters recommended for production
  node_locations = var.regional ? var.node_locations : null

  # We can't create a cluster with no node pool defined, but we want to only use
  # separately managed node pools. So we create the smallest possible default
  # node pool and immediately delete it.
  remove_default_node_pool = true
  initial_node_count       = 1

  network    = var.network_self_link
  subnetwork = var.subnetwork_self_link

  # IP allocation policy for VPC-native cluster
  ip_allocation_policy {
    cluster_secondary_range_name  = var.pods_range_name
    services_secondary_range_name = var.services_range_name
  }

  # Networking configuration
  networking_mode = "VPC_NATIVE"

  # Enable network policy
  network_policy {
    enabled  = var.enable_network_policy
    provider = var.enable_network_policy ? "PROVIDER_UNSPECIFIED" : null
  }

  # Addons
  addons_config {
    http_load_balancing {
      disabled = !var.enable_http_load_balancing
    }
    horizontal_pod_autoscaling {
      disabled = !var.enable_horizontal_pod_autoscaling
    }
    network_policy_config {
      disabled = !var.enable_network_policy
    }
    gce_persistent_disk_csi_driver_config {
      enabled = var.enable_gce_persistent_disk_csi_driver
    }
  }

  # Workload Identity
  workload_identity_config {
    workload_pool = "${var.project_id}.svc.id.goog"
  }

  # Binary Authorization
  binary_authorization {
    evaluation_mode = var.enable_binary_authorization ? "PROJECT_SINGLETON_POLICY_ENFORCE" : "DISABLED"
  }

  # Logging and Monitoring
  logging_config {
    enable_components = var.logging_components
  }

  monitoring_config {
    enable_components = var.monitoring_components
    managed_prometheus {
      enabled = var.enable_managed_prometheus
    }
  }

  # Maintenance policy
  maintenance_policy {
    daily_maintenance_window {
      start_time = var.maintenance_start_time
    }
  }

  # Private cluster config
  private_cluster_config {
    enable_private_nodes    = var.enable_private_nodes
    enable_private_endpoint = var.enable_private_endpoint
    master_ipv4_cidr_block  = var.master_ipv4_cidr_block

    master_global_access_config {
      enabled = var.master_global_access
    }
  }

  # Master authorized networks
  dynamic "master_authorized_networks_config" {
    for_each = length(var.master_authorized_networks) > 0 ? [1] : []
    content {
      dynamic "cidr_blocks" {
        for_each = var.master_authorized_networks
        content {
          cidr_block   = cidr_blocks.value.cidr_block
          display_name = cidr_blocks.value.display_name
        }
      }
    }
  }

  # Database encryption
  database_encryption {
    state    = var.database_encryption_key != null ? "ENCRYPTED" : "DECRYPTED"
    key_name = var.database_encryption_key
  }

  # Release channel
  release_channel {
    channel = var.release_channel
  }

  # Resource labels
  resource_labels = local.common_labels

  project = var.project_id

  # Timeouts
  timeouts {
    create = "45m"
    update = "45m"
    delete = "45m"
  }
}

# GKE Node Pools
resource "google_container_node_pool" "pools" {
  for_each = var.node_pools

  name     = each.key
  location = var.regional ? var.region : var.zone
  cluster  = google_container_cluster.main.name

  node_count = var.regional ? null : each.value.node_count

  # Autoscaling
  dynamic "autoscaling" {
    for_each = each.value.autoscaling.enabled ? [1] : []
    content {
      min_node_count       = each.value.autoscaling.min_node_count
      max_node_count       = each.value.autoscaling.max_node_count
      location_policy      = each.value.autoscaling.location_policy
      total_min_node_count = var.regional ? each.value.autoscaling.total_min_node_count : null
      total_max_node_count = var.regional ? each.value.autoscaling.total_max_node_count : null
    }
  }

  # Node configuration
  node_config {
    machine_type = each.value.machine_type
    disk_size_gb = each.value.disk_size_gb
    disk_type    = each.value.disk_type
    image_type   = each.value.image_type

    # Service account
    service_account = var.node_service_account
    oauth_scopes = [
      "https://www.googleapis.com/auth/cloud-platform"
    ]

    # Labels
    labels = merge(
      local.common_labels,
      {
        node_pool = each.key
      },
      each.value.labels
    )

    # Tags
    tags = concat(
      ["gke-node", "${var.cluster_name}-node"],
      each.value.tags
    )

    # Taints
    dynamic "taint" {
      for_each = each.value.taints
      content {
        key    = taint.value.key
        value  = taint.value.value
        effect = taint.value.effect
      }
    }

    # Metadata
    metadata = {
      disable-legacy-endpoints = "true"
    }

    # Shielded instance config
    shielded_instance_config {
      enable_secure_boot          = each.value.enable_secure_boot
      enable_integrity_monitoring = each.value.enable_integrity_monitoring
    }

    # Workload identity
    workload_metadata_config {
      mode = "GKE_METADATA"
    }

    # GCE instance metadata
    min_cpu_platform = each.value.min_cpu_platform

    # Spot instances (preemptible)
    preemptible = each.value.preemptible
    spot        = each.value.spot
  }

  # Upgrade settings
  upgrade_settings {
    max_surge       = each.value.max_surge
    max_unavailable = each.value.max_unavailable
    strategy        = each.value.upgrade_strategy
  }

  # Management
  management {
    auto_repair  = each.value.auto_repair
    auto_upgrade = each.value.auto_upgrade
  }

  project = var.project_id

  timeouts {
    create = "45m"
    update = "45m"
    delete = "45m"
  }
}
