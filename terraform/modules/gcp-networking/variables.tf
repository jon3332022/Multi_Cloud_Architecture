# ========================================
# GCP Networking Module - Variables
# ========================================

variable "project_id" {
  description = "GCP Project ID"
  type        = string
}

variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "subnets" {
  description = "Map of subnets to create"
  type = map(object({
    region              = string
    ip_cidr_range       = string
    pods_cidr_range     = string
    services_cidr_range = string
  }))
}

variable "enable_nat" {
  description = "Enable Cloud NAT for private subnets"
  type        = bool
  default     = true
}

variable "strict_security" {
  description = "Enable strict security rules (deny all egress)"
  type        = bool
  default     = false
}

variable "enable_private_service_connection" {
  description = "Enable private service connection for Google services"
  type        = bool
  default     = true
}

variable "peering_networks" {
  description = "Map of VPC peering configurations"
  type = map(object({
    peer_network_id      = string
    import_custom_routes = bool
    export_custom_routes = bool
  }))
  default = {}
}

variable "common_labels" {
  description = "Common labels to apply to all resources"
  type        = map(string)
  default     = {}
}
