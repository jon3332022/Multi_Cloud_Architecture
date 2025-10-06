# Multi-Cloud Platform Infrastructure

<div align="center">

![Multi-Cloud](https://img.shields.io/badge/Multi--Cloud-AWS%20%2B%20GCP-blue)
![Terraform](https://img.shields.io/badge/IaC-Terraform-623CE4)
![Kubernetes](https://img.shields.io/badge/Platform-Kubernetes-326CE5)
![License](https://img.shields.io/badge/License-MIT-green)

**Production-ready multi-cloud infrastructure with AWS and GCP using Terraform and Kubernetes**

[Features](#features) • [Architecture](#architecture) • [Quick Start](#quick-start) • [Documentation](#documentation)

</div>

---

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Architecture](#architecture)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Project Structure](#project-structure)
- [Deployment Guide](#deployment-guide)
- [Operational Runbooks](#operational-runbooks)
- [Security](#security)
- [Cost Optimization](#cost-optimization)
- [Disaster Recovery](#disaster-recovery)
- [Contributing](#contributing)

---

## 🎯 Overview

This repository contains a production-ready, enterprise-grade multi-cloud infrastructure platform that deploys to both **AWS** (primary) and **GCP** (secondary/DR) using Infrastructure as Code (Terraform) and container orchestration (Kubernetes).

### Key Objectives

- **High Availability**: Multi-region, multi-cloud deployment with automatic failover
- **Security First**: Encryption at rest/transit, IAM least privilege, network segmentation
- **Scalability**: Auto-scaling infrastructure and applications
- **Observability**: Comprehensive monitoring, logging, and tracing
- **Cost Optimization**: Right-sizing, spot instances, automated cost tracking
- **Compliance**: Policy enforcement, security scanning, audit logging

---

## ✨ Features

### Infrastructure as Code (Terraform)

- ✅ **Modular Design**: Reusable Terraform modules for networking, compute, security
- ✅ **Multi-Environment**: Separate dev, staging, and production environments
- ✅ **Remote State**: Secure state management with S3/DynamoDB (AWS) and GCS (GCP)
- ✅ **Drift Detection**: Automated detection of infrastructure changes
- ✅ **Cost Tagging**: Comprehensive resource tagging for cost allocation

### Kubernetes Platform

- ✅ **Managed Clusters**: EKS (AWS) and GKE (GCP) with auto-scaling
- ✅ **High Availability**: Multi-AZ deployments with pod anti-affinity
- ✅ **Security**: Network policies, pod security policies, RBAC
- ✅ **Service Mesh**: Ready for Istio/Linkerd integration
- ✅ **GitOps**: Declarative configuration with version control

### CI/CD

- ✅ **Automated Pipelines**: GitHub Actions for infrastructure and application deployment
- ✅ **Security Scanning**: Checkov, TFSec, Trivy for vulnerability detection
- ✅ **Policy Enforcement**: OPA Gatekeeper for Kubernetes policy validation
- ✅ **Blue/Green Deployments**: Zero-downtime deployments with automatic rollback
- ✅ **Approval Gates**: Manual approval required for production changes

### Observability

- ✅ **Metrics**: Prometheus + Grafana with pre-built dashboards
- ✅ **Logging**: Centralized logging with CloudWatch/Cloud Logging
- ✅ **Tracing**: OpenTelemetry for distributed tracing
- ✅ **Alerting**: Multi-channel alerting (Slack, PagerDuty, email)

### Security

- ✅ **Encryption**: KMS encryption for secrets and data at rest
- ✅ **Network Security**: VPC isolation, private subnets, security groups
- ✅ **Secrets Management**: Integration with AWS Secrets Manager / GCP Secret Manager
- ✅ **Compliance**: CIS benchmarks, SOC 2 controls
- ✅ **Vulnerability Scanning**: Automated container and infrastructure scanning

---

## 🏗 Architecture

```mermaid
graph TB
    subgraph "External Traffic"
        Users[Users/Clients]
        DNS[Route53 / Cloud DNS<br/>Weighted Routing]
    end

    subgraph "AWS Primary Region - us-east-1"
        subgraph "VPC 10.0.0.0/16"
            ALB_AWS[Application Load Balancer]
            
            subgraph "Public Subnets"
                NAT_AWS[NAT Gateways]
            end
            
            subgraph "Private Subnets"
                subgraph "EKS Cluster"
                    EKS_NG1[Node Group 1<br/>t3.medium x 2-4]
                    EKS_NG2[Node Group 2<br/>Spot Instances]
                    
                    subgraph "Workloads"
                        APP_AWS[Application Pods]
                        PROM_AWS[Prometheus]
                        GRAF_AWS[Grafana]
                    end
                end
            end
        end
        
        subgraph "Data Layer"
            RDS_AWS[(RDS PostgreSQL<br/>Multi-AZ)]
            S3_AWS[S3 Buckets<br/>Encrypted]
            SECRETS_AWS[Secrets Manager]
        end
        
        KMS_AWS[KMS<br/>Encryption Keys]
    end

    subgraph "GCP Secondary Region - us-central1"
        subgraph "VPC 10.1.0.0/16"
            GLB_GCP[Global Load Balancer]
            
            subgraph "Private Subnet"
                subgraph "GKE Cluster"
                    GKE_NP1[Node Pool 1<br/>n1-standard-2]
                    
                    subgraph "Workloads"
                        APP_GCP[Application Pods]
                        PROM_GCP[Prometheus]
                    end
                end
            end
        end
        
        subgraph "Data Layer"
            CLOUDSQL_GCP[(Cloud SQL<br/>HA)]
            GCS_GCP[Cloud Storage<br/>Encrypted]
            SECRET_GCP[Secret Manager]
        end
        
        KMS_GCP[Cloud KMS]
    end

    subgraph "Monitoring & Observability"
        CLOUDWATCH[CloudWatch]
        CLOUDLOGGING[Cloud Logging]
        ALERTMGR[AlertManager]
    end

    subgraph "CI/CD"
        GITHUB[GitHub Actions]
        ECR[AWS ECR]
        GCR[GCP GCR]
    end

    Users -->|HTTPS| DNS
    DNS -->|70% Traffic| ALB_AWS
    DNS -->|30% Traffic| GLB_GCP
    
    ALB_AWS --> APP_AWS
    GLB_GCP --> APP_GCP
    
    APP_AWS --> RDS_AWS
    APP_AWS --> S3_AWS
    APP_AWS --> SECRETS_AWS
    
    APP_GCP --> CLOUDSQL_GCP
    APP_GCP --> GCS_GCP
    APP_GCP --> SECRET_GCP
    
    PROM_AWS --> GRAF_AWS
    PROM_AWS --> ALERTMGR
    PROM_GCP --> ALERTMGR
    
    EKS_NG1 --> CLOUDWATCH
    GKE_NP1 --> CLOUDLOGGING
    
    GITHUB -->|Deploy| ECR
    GITHUB -->|Deploy| GCR
    ECR --> APP_AWS
    GCR --> APP_GCP
    
    KMS_AWS -.->|Encrypt| RDS_AWS
    KMS_AWS -.->|Encrypt| S3_AWS
    KMS_AWS -.->|Encrypt| SECRETS_AWS
    
    KMS_GCP -.->|Encrypt| CLOUDSQL_GCP
    KMS_GCP -.->|Encrypt| GCS_GCP

    style Users fill:#e1f5ff
    style DNS fill:#fff4e1
    style ALB_AWS fill:#ff9900
    style GLB_GCP fill:#4285f4
    style EKS_NG1 fill:#ff9900
    style GKE_NP1 fill:#4285f4
    style GITHUB fill:#24292e
```

### Architecture Highlights

#### AWS (Primary)
- **Region**: us-east-1 (configurable)
- **VPC**: 10.0.0.0/16 with public/private subnets across 3 AZs
- **Compute**: EKS 1.28 with managed node groups (on-demand + spot)
- **Storage**: S3 with versioning and encryption
- **Database**: RDS PostgreSQL Multi-AZ (optional)
- **Security**: KMS encryption, Secrets Manager, VPC Flow Logs

#### GCP (Secondary/DR)
- **Region**: us-central1 (configurable)
- **VPC**: 10.1.0.0/16 with private subnets
- **Compute**: GKE regional cluster with auto-scaling
- **Storage**: Cloud Storage with versioning
- **Database**: Cloud SQL with HA (optional)
- **Security**: Cloud KMS, Secret Manager

#### Cross-Cloud
- **DNS**: Route 53 (AWS) with health checks for failover
- **VPN**: Site-to-Site VPN for secure cross-cloud communication (optional)
- **Replication**: Automated data replication between clouds
- **Monitoring**: Unified observability stack

---

## 📦 Prerequisites

### Required Tools

```bash
# Terraform
terraform >= 1.5.0

# Cloud CLIs
aws-cli >= 2.13.0
gcloud >= 450.0.0

# Kubernetes Tools
kubectl >= 1.28.0
helm >= 3.12.0

# Optional but Recommended
pre-commit >= 3.3.0
tflint >= 0.48.0
checkov >= 3.0.0
```

### Cloud Accounts & Permissions

#### AWS
- AWS Account with administrative access
- IAM user or role with permissions to create:
  - VPC, Subnets, Route Tables, NAT Gateways
  - EKS Clusters, Node Groups
  - KMS Keys, Secrets Manager
  - S3 Buckets, DynamoDB Tables
  - IAM Roles and Policies

#### GCP
- GCP Project with billing enabled
- Service Account with roles:
  - `roles/compute.admin`
  - `roles/container.admin`
  - `roles/iam.serviceAccountAdmin`
  - `roles/cloudkms.admin`
  - `roles/storage.admin`

### GitHub Secrets

Configure these secrets in your GitHub repository:

```yaml
# AWS Credentials
AWS_ACCESS_KEY_ID
AWS_SECRET_ACCESS_KEY
AWS_ACCESS_KEY_ID_PROD
AWS_SECRET_ACCESS_KEY_PROD

# GCP Credentials
GCP_CREDENTIALS  # Service account JSON
GCP_CREDENTIALS_PROD
GCP_PROJECT_ID

# AWS Account
AWS_ACCOUNT_ID
```

---

## 🚀 Quick Start

### 1. Clone Repository

```bash
git clone https://github.com/jon3332022/Multi_Cloud_Architecture
cd multicloud-platform
```

### 2. Configure Terraform Variables

```bash
# Copy example variables
cd terraform/environments/dev
cp terraform.tfvars.example terraform.tfvars

# Edit with your values
nano terraform.tfvars
```

Update the following required variables:
- `gcp_project_id`: Your GCP project ID
- `gcp_node_service_account`: GCP service account email
- Other environment-specific values

### 3. Initialize Backend

```bash
# Create S3 bucket for Terraform state (AWS)
aws s3api create-bucket \
  --bucket your-project-terraform-state-dev \
  --region us-east-1

aws s3api put-bucket-versioning \
  --bucket your-project-terraform-state-dev \
  --versioning-configuration Status=Enabled

# Create DynamoDB table for state locking
aws dynamodb create-table \
  --table-name terraform-state-lock-dev \
  --attribute-definitions AttributeName=LockID,AttributeType=S \
  --key-schema AttributeName=LockID,KeyType=HASH \
  --billing-mode PAY_PER_REQUEST \
  --region us-east-1
```

### 4. Deploy Infrastructure

```bash
# Initialize Terraform
terraform init

# Review the plan
terraform plan

# Apply infrastructure
terraform apply

# Expected time: 15-20 minutes for initial deployment
```

### 5. Configure kubectl

```bash
# AWS EKS
aws eks update-kubeconfig --name multicloud-platform-dev-eks --region us-east-1

# GCP GKE
gcloud container clusters get-credentials multicloud-platform-dev-gke --region us-central1

# Verify clusters
kubectl config get-contexts
kubectl get nodes
```

### 6. Deploy Sample Application

```bash
# Deploy to Kubernetes
kubectl apply -f kubernetes/base/

# Verify deployment
kubectl get pods
kubectl get svc
kubectl get ingress
```

### 7. Install Monitoring Stack

```bash
# Add Prometheus Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus + Grafana
helm install prometheus prometheus-community/kube-prometheus-stack \
  -f kubernetes/helm-charts/prometheus-values.yaml \
  -n monitoring --create-namespace

# Access Grafana (port-forward)
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# Login: admin / changeme (change in production!)
```

---

## 📁 Project Structure

```
multicloud-platform/
├── .github/
│   └── workflows/
│       ├── terraform.yml          # Terraform CI/CD pipeline
│       └── kubernetes.yml         # Kubernetes deployment pipeline
├── terraform/
│   ├── modules/                   # Reusable Terraform modules
│   │   ├── aws-networking/        # AWS VPC, subnets, NAT
│   │   ├── aws-eks/               # EKS cluster and node groups
│   │   ├── aws-kms/               # KMS keys for encryption
│   │   ├── gcp-networking/        # GCP VPC and subnets
│   │   └── gcp-gke/               # GKE cluster and node pools
│   └── environments/              # Environment-specific configurations
│       ├── dev/                   # Development environment
│       ├── staging/               # Staging environment
│       └── prod/                  # Production environment
├── kubernetes/
│   ├── base/                      # Base Kubernetes manifests
│   ├── overlays/                  # Kustomize overlays per environment
│   └── helm-charts/               # Helm chart values
├── policies/
│   └── gatekeeper/                # OPA Gatekeeper policies
├── scripts/                       # Utility scripts
├── tests/                         # Infrastructure tests
├── docs/                          # Additional documentation
├── .pre-commit-config.yaml        # Pre-commit hooks
├── .checkov.yml                   # Checkov configuration
├── .tflint.hcl                    # TFLint configuration
└── README.md                      # This file
```

---

## 📖 Deployment Guide

### Development Environment

**Time**: ~20 minutes | **Cost**: ~$150/month

```bash
cd terraform/environments/dev
terraform init
terraform plan
terraform apply
```

**Resources Created**:
- AWS: VPC, EKS cluster (2x t3.medium nodes), KMS keys
- GCP: VPC, GKE cluster (1x n1-standard-2 node)
- Monitoring: Prometheus, Grafana

### Production Environment

**Time**: ~30 minutes | **Cost**: ~$800+/month

⚠️ **Requires Manual Approval** in GitHub Actions

```bash
cd terraform/environments/prod
terraform init
terraform plan
# Review carefully!
terraform apply
```

---

## 📚 Operational Runbooks

### Check Cluster Health

```bash
# EKS Health
kubectl get nodes
kubectl get pods --all-namespaces
kubectl top nodes

# GKE Health
kubectl get nodes --context=gke_context
kubectl get pods --all-namespaces --context=gke_context
```

### Scale Application

```bash
# Manual scaling
kubectl scale deployment sample-app --replicas=5

# HPA will auto-scale based on CPU/memory
kubectl get hpa
```

### Disaster Recovery - Failover to GCP

```bash
# 1. Update DNS weights in Route 53
# 2. Scale up GKE cluster
gcloud container clusters resize multicloud-platform-prod-gke \
  --node-pool general \
  --num-nodes 6 \
  --region us-central1

# 3. Verify traffic shift
```

---

## 🔒 Security

### Encryption

- **At Rest**: All data encrypted using KMS/Cloud KMS
- **In Transit**: TLS 1.3 for all communications
- **Secrets**: AWS Secrets Manager / GCP Secret Manager

### Network Security

- **Private Subnets**: Workloads run in private subnets only
- **Network Policies**: Kubernetes network policies enforce pod-to-pod communication
- **Security Groups**: Least privilege firewall rules
- **VPC Flow Logs**: Network traffic monitoring enabled

### IAM & RBAC

- **Least Privilege**: IAM roles with minimum required permissions
- **IRSA**: IAM Roles for Service Accounts (AWS)
- **Workload Identity**: GCP Workload Identity for pods
- **RBAC**: Kubernetes Role-Based Access Control

---

## 💰 Cost Optimization

### Current Costs (Estimated)

| Environment | AWS | GCP | Total/Month |
|------------|-----|-----|-------------|
| Dev | $100 | $50 | **$150** |
| Staging | $200 | $100 | **$300** |
| Production | $600 | $200 | **$800** |

### Cost Optimization Strategies

1. **Right-Sizing**: Regular review of resource utilization
2. **Spot Instances**: 70% cost savings configured in dev
3. **Auto-Scaling**: HPA and Cluster Autoscaler enabled
4. **Resource Tagging**: All resources tagged for cost allocation
5. **Budget Alerts**: Configured in AWS/GCP

---

## 🔄 Disaster Recovery

### RTO and RPO Targets

| Tier | RTO | RPO | Strategy |
|------|-----|-----|----------|
| Tier 1 (Critical) | < 1 hour | < 15 minutes | Active-Active Multi-Cloud |
| Tier 2 (Important) | < 4 hours | < 1 hour | Active-Passive with automated failover |
| Tier 3 (Standard) | < 24 hours | < 4 hours | Backup and restore |

### DNS Failover (Automated)

Route 53 health checks automatically failover:
- Primary (AWS): 70% weight
- Secondary (GCP): 30% weight
- Failover threshold: 3 consecutive health check failures

---

## 🤝 Contributing

We welcome contributions! Please follow these steps:

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/amazing-feature`)
3. Make your changes
4. Run pre-commit hooks (`pre-commit run --all-files`)
5. Commit changes (`git commit -m 'Add amazing feature'`)
6. Push to branch (`git push origin feature/amazing-feature`)
7. Open a Pull Request

---

## 📄 License

This project is licensed under the Jonathan Reyes License.

---

## 🆘 Support

- **Documentation**: [docs/](docs/)
- **Issues**: GitHub Issues
- **Discussions**: GitHub Discussions

---

<div align="center">

**Built with ❤️ by the Platform Team**

⭐ Star us on GitHub — it helps!

</div>
