# ========================================
# Terraform Variables - Dev Environment
# ========================================

# ========================================
# General Variables
# ========================================

variable "project_name" {
  description = "Name of the project"
  type        = string
  default     = "multicloud-platform"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "dev"
}

variable "owner" {
  description = "Owner of the infrastructure"
  type        = string
  default     = "platform-team"
}

variable "cost_center" {
  description = "Cost center for billing"
  type        = string
  default     = "engineering"
}

# ========================================
# AWS Variables
# ========================================

variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-east-1"
}

variable "aws_vpc_cidr" {
  description = "CIDR block for AWS VPC"
  type        = string
  default     = "10.0.0.0/16"
}

variable "aws_public_subnet_cidrs" {
  description = "CIDR blocks for AWS public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "aws_private_subnet_cidrs" {
  description = "CIDR blocks for AWS private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
}

variable "eks_kubernetes_version" {
  description = "Kubernetes version for EKS"
  type        = string
  default     = "1.28"
}

variable "eks_node_groups" {
  description = "EKS node group configurations"
  type = map(object({
    desired_size   = number
    max_size       = number
    min_size       = number
    instance_types = list(string)
    capacity_type  = string
    disk_size      = number
    labels         = map(string)
    taints         = list(object({
      key    = string
      value  = string
      effect = string
    }))
    tags = map(string)
  }))
  default = {
    general = {
      desired_size   = 2
      max_size       = 4
      min_size       = 1
      instance_types = ["t3.medium"]
      capacity_type  = "ON_DEMAND"
      disk_size      = 50
      labels = {
        workload = "general"
      }
      taints = []
      tags = {
        NodeGroup = "general"
      }
    }
  }
}

# ========================================
# GCP Variables
# ========================================

variable "gcp_project_id" {
  description = "GCP project ID"
  type        = string
}

variable "gcp_region" {
  description = "GCP region"
  type        = string
  default     = "us-central1"
}

variable "gcp_node_locations" {
  description = "GCP zones for GKE nodes"
  type        = list(string)
  default     = ["us-central1-a", "us-central1-b", "us-central1-c"]
}

variable "gcp_subnets" {
  description = "GCP subnet configurations"
  type = map(object({
    region              = string
    ip_cidr_range       = string
    pods_cidr_range     = string
    services_cidr_range = string
  }))
  default = {
    main = {
      region              = "us-central1"
      ip_cidr_range       = "10.1.0.0/24"
      pods_cidr_range     = "10.2.0.0/16"
      services_cidr_range = "10.3.0.0/16"
    }
  }
}

variable "gcp_node_service_account" {
  description = "Service account email for GKE nodes"
  type        = string
}

variable "gke_node_pools" {
  description = "GKE node pool configurations"
  type = map(object({
    node_count   = number
    machine_type = string
    disk_size_gb = number
    disk_type    = string
    image_type   = string
    autoscaling = object({
      enabled              = bool
      min_node_count       = number
      max_node_count       = number
      location_policy      = string
      total_min_node_count = number
      total_max_node_count = number
    })
    labels = map(string)
    tags   = list(string)
    taints = list(object({
      key    = string
      value  = string
      effect = string
    }))
    enable_secure_boot          = bool
    enable_integrity_monitoring = bool
    min_cpu_platform            = string
    preemptible                 = bool
    spot                        = bool
    max_surge                   = number
    max_unavailable             = number
    upgrade_strategy            = string
    auto_repair                 = bool
    auto_upgrade                = bool
  }))
  default = {
    general = {
      node_count   = 1
      machine_type = "n1-standard-2"
      disk_size_gb = 50
      disk_type    = "pd-standard"
      image_type   = "COS_CONTAINERD"
      autoscaling = {
        enabled              = true
        min_node_count       = 1
        max_node_count       = 3
        location_policy      = "BALANCED"
        total_min_node_count = 1
        total_max_node_count = 9
      }
      labels = {
        workload = "general"
      }
      tags                        = ["gke-node"]
      taints                      = []
      enable_secure_boot          = true
      enable_integrity_monitoring = true
      min_cpu_platform            = ""
      preemptible                 = false
      spot                        = false
      max_surge                   = 1
      max_unavailable             = 0
      upgrade_strategy            = "SURGE"
      auto_repair                 = true
      auto_upgrade                = true
    }
  }
}
