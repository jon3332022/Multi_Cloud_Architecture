# ========================================
# AWS KMS Module - Variables
# ========================================

variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "deletion_window_in_days" {
  description = "Duration in days before KMS key is deleted"
  type        = number
  default     = 30
  validation {
    condition     = var.deletion_window_in_days >= 7 && var.deletion_window_in_days <= 30
    error_message = "Deletion window must be between 7 and 30 days."
  }
}

variable "create_rds_key" {
  description = "Create KMS key for RDS"
  type        = bool
  default     = false
}

variable "create_s3_key" {
  description = "Create KMS key for S3"
  type        = bool
  default     = false
}

variable "create_secrets_key" {
  description = "Create KMS key for Secrets Manager"
  type        = bool
  default     = true
}

variable "common_tags" {
  description = "Common tags to apply to all resources"
  type        = map(string)
  default     = {}
}
