# ========================================
# Terraform Main Configuration - Dev Environment
# ========================================

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.23"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.11"
    }
  }
}

# ========================================
# Provider Configuration - AWS
# ========================================

provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Environment = var.environment
      Project     = var.project_name
      ManagedBy   = "terraform"
      Owner       = var.owner
      CostCenter  = var.cost_center
    }
  }
}

# ========================================
# Provider Configuration - GCP
# ========================================

provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

provider "google-beta" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

# ========================================
# Local Variables
# ========================================

locals {
  common_tags = {
    Environment = var.environment
    Project     = var.project_name
    Owner       = var.owner
    CostCenter  = var.cost_center
  }

  common_labels = {
    environment = var.environment
    project     = var.project_name
    owner       = var.owner
    cost_center = var.cost_center
  }

  eks_cluster_name = "${var.project_name}-${var.environment}-eks"
  gke_cluster_name = "${var.project_name}-${var.environment}-gke"
}

# ========================================
# Data Sources
# ========================================

data "aws_availability_zones" "available" {
  state = "available"
}

# ========================================
# AWS KMS Module
# ========================================

module "aws_kms" {
  source = "../../modules/aws-kms"

  project_name  = var.project_name
  environment   = var.environment
  cluster_name  = local.eks_cluster_name
  common_tags   = local.common_tags

  create_rds_key     = true
  create_s3_key      = true
  create_secrets_key = true
}

# ========================================
# AWS Networking Module
# ========================================

module "aws_networking" {
  source = "../../modules/aws-networking"

  project_name       = var.project_name
  environment        = var.environment
  vpc_cidr          = var.aws_vpc_cidr
  availability_zones = slice(data.aws_availability_zones.available.names, 0, 3)
  
  public_subnet_cidrs  = var.aws_public_subnet_cidrs
  private_subnet_cidrs = var.aws_private_subnet_cidrs
  
  cluster_name       = local.eks_cluster_name
  enable_nat_gateway = true
  enable_flow_logs   = true
  
  common_tags = local.common_tags
}

# ========================================
# AWS EKS Module
# ========================================

module "aws_eks" {
  source = "../../modules/aws-eks"

  cluster_name        = local.eks_cluster_name
  environment         = var.environment
  kubernetes_version  = var.eks_kubernetes_version
  
  vpc_id              = module.aws_networking.vpc_id
  private_subnet_ids  = module.aws_networking.private_subnet_ids
  public_subnet_ids   = module.aws_networking.public_subnet_ids
  
  kms_key_arn         = module.aws_kms.eks_kms_key_arn
  
  endpoint_private_access = true
  endpoint_public_access  = true
  
  node_groups = var.eks_node_groups
  
  common_tags = local.common_tags
  
  depends_on = [module.aws_networking]
}

# ========================================
# GCP Networking Module
# ========================================

module "gcp_networking" {
  source = "../../modules/gcp-networking"

  project_id   = var.gcp_project_id
  project_name = var.project_name
  environment  = var.environment
  
  subnets = var.gcp_subnets
  
  enable_nat                        = true
  enable_private_service_connection = true
  
  common_labels = local.common_labels
}

# ========================================
# GCP GKE Module
# ========================================

module "gcp_gke" {
  source = "../../modules/gcp-gke"

  project_id   = var.gcp_project_id
  cluster_name = local.gke_cluster_name
  environment  = var.environment
  
  region         = var.gcp_region
  regional       = true
  node_locations = var.gcp_node_locations
  
  network_self_link    = module.gcp_networking.network_self_link
  subnetwork_self_link = module.gcp_networking.subnet_self_links["main"]
  
  pods_range_name     = "main-pods"
  services_range_name = "main-services"
  
  enable_private_nodes    = true
  enable_private_endpoint = false
  
  node_service_account = var.gcp_node_service_account
  node_pools          = var.gke_node_pools
  
  common_labels = local.common_labels
  
  depends_on = [module.gcp_networking]
}
