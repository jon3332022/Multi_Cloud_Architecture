# ========================================
# Terraform Outputs - Dev Environment
# ========================================

# ========================================
# AWS Outputs
# ========================================

output "aws_vpc_id" {
  description = "AWS VPC ID"
  value       = module.aws_networking.vpc_id
}

output "aws_eks_cluster_name" {
  description = "AWS EKS cluster name"
  value       = module.aws_eks.cluster_id
}

output "aws_eks_cluster_endpoint" {
  description = "AWS EKS cluster endpoint"
  value       = module.aws_eks.cluster_endpoint
  sensitive   = true
}

output "aws_eks_kubeconfig_command" {
  description = "Command to configure kubectl for EKS"
  value       = module.aws_eks.kubeconfig_command
}

output "aws_eks_oidc_provider_arn" {
  description = "ARN of the OIDC provider for EKS"
  value       = module.aws_eks.oidc_provider_arn
}

# ========================================
# GCP Outputs
# ========================================

output "gcp_network_name" {
  description = "GCP VPC network name"
  value       = module.gcp_networking.network_name
}

output "gcp_gke_cluster_name" {
  description = "GCP GKE cluster name"
  value       = module.gcp_gke.cluster_name
}

output "gcp_gke_cluster_endpoint" {
  description = "GCP GKE cluster endpoint"
  value       = module.gcp_gke.cluster_endpoint
  sensitive   = true
}

output "gcp_gke_kubeconfig_command" {
  description = "Command to configure kubectl for GKE"
  value       = module.gcp_gke.kubeconfig_command
}

# ========================================
# KMS Outputs
# ========================================

output "aws_kms_eks_key_arn" {
  description = "ARN of the KMS key for EKS"
  value       = module.aws_kms.eks_kms_key_arn
}

# ========================================
# Networking Outputs
# ========================================

output "aws_nat_gateway_ips" {
  description = "AWS NAT Gateway public IPs"
  value       = module.aws_networking.nat_gateway_ips
}

# ========================================
# Quick Start Guide
# ========================================

output "quick_start_guide" {
  description = "Quick start commands for accessing clusters"
  value = <<-EOT
    
    ╔═══════════════════════════════════════════════════════════════╗
    ║         Multi-Cloud Platform - Dev Environment                ║
    ╚═══════════════════════════════════════════════════════════════╝
    
    AWS EKS Cluster:
    ----------------
    ${module.aws_eks.kubeconfig_command}
    kubectl get nodes
    
    GCP GKE Cluster:
    ----------------
    ${module.gcp_gke.kubeconfig_command}
    kubectl get nodes
    
    Switch between contexts:
    ------------------------
    kubectl config get-contexts
    kubectl config use-context <context-name>
    
  EOT
}
