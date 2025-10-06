#!/bin/bash

# ========================================
# Bootstrap Script - Quick Environment Setup
# ========================================
# This script automates the initial setup of the multi-cloud platform
# Usage: ./scripts/bootstrap.sh [dev|staging|prod]

set -e  # Exit on error
set -u  # Exit on undefined variable
set -o pipefail  # Exit on pipe failure

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ENVIRONMENT="${1:-dev}"
AWS_REGION="${AWS_REGION:-us-east-1}"
GCP_REGION="${GCP_REGION:-us-central1}"
PROJECT_NAME="${PROJECT_NAME:-multicloud-platform}"

# Script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
ROOT_DIR="$(dirname "$SCRIPT_DIR")"

# Functions
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    print_info "Checking prerequisites..."
    
    local tools=("terraform" "aws" "gcloud" "kubectl" "helm")
    local missing=()
    
    for tool in "${tools[@]}"; do
        if ! command -v "$tool" &> /dev/null; then
            missing+=("$tool")
        fi
    done
    
    if [ ${#missing[@]} -ne 0 ]; then
        print_error "Missing required tools: ${missing[*]}"
        print_info "Install missing tools with: make install-tools"
        exit 1
    fi
    
    print_success "All prerequisites installed"
}

check_aws_credentials() {
    print_info "Checking AWS credentials..."
    
    if ! aws sts get-caller-identity &> /dev/null; then
        print_error "AWS credentials not configured"
        print_info "Run: aws configure"
        exit 1
    fi
    
    print_success "AWS credentials valid"
}

check_gcp_credentials() {
    print_info "Checking GCP credentials..."
    
    if ! gcloud auth list --filter=status:ACTIVE --format="value(account)" &> /dev/null; then
        print_error "GCP credentials not configured"
        print_info "Run: gcloud auth login"
        exit 1
    fi
    
    print_success "GCP credentials valid"
}

setup_backend() {
    print_info "Setting up Terraform backend..."
    
    local bucket_name="${PROJECT_NAME}-terraform-state-${ENVIRONMENT}"
    local dynamodb_table="terraform-state-lock-${ENVIRONMENT}"
    
    # Check if S3 bucket exists
    if aws s3 ls "s3://${bucket_name}" 2>&1 | grep -q 'NoSuchBucket'; then
        print_info "Creating S3 bucket: ${bucket_name}"
        
        aws s3api create-bucket \
            --bucket "${bucket_name}" \
            --region "${AWS_REGION}" \
            --create-bucket-configuration LocationConstraint="${AWS_REGION}" 2>/dev/null || \
        aws s3api create-bucket \
            --bucket "${bucket_name}" \
            --region us-east-1
        
        # Enable versioning
        aws s3api put-bucket-versioning \
            --bucket "${bucket_name}" \
            --versioning-configuration Status=Enabled
        
        # Enable encryption
        aws s3api put-bucket-encryption \
            --bucket "${bucket_name}" \
            --server-side-encryption-configuration '{
                "Rules": [{
                    "ApplyServerSideEncryptionByDefault": {
                        "SSEAlgorithm": "AES256"
                    }
                }]
            }'
        
        # Block public access
        aws s3api put-public-access-block \
            --bucket "${bucket_name}" \
            --public-access-block-configuration \
                BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true
        
        print_success "S3 bucket created: ${bucket_name}"
    else
        print_info "S3 bucket already exists: ${bucket_name}"
    fi
    
    # Check if DynamoDB table exists
    if ! aws dynamodb describe-table --table-name "${dynamodb_table}" &> /dev/null; then
        print_info "Creating DynamoDB table: ${dynamodb_table}"
        
        aws dynamodb create-table \
            --table-name "${dynamodb_table}" \
            --attribute-definitions AttributeName=LockID,AttributeType=S \
            --key-schema AttributeName=LockID,KeyType=HASH \
            --billing-mode PAY_PER_REQUEST \
            --region "${AWS_REGION}"
        
        print_success "DynamoDB table created: ${dynamodb_table}"
    else
        print_info "DynamoDB table already exists: ${dynamodb_table}"
    fi
}

initialize_terraform() {
    print_info "Initializing Terraform..."
    
    cd "${ROOT_DIR}/terraform/environments/${ENVIRONMENT}"
    
    # Check if terraform.tfvars exists
    if [ ! -f terraform.tfvars ]; then
        print_warning "terraform.tfvars not found"
        
        if [ -f terraform.tfvars.example ]; then
            print_info "Copying terraform.tfvars.example to terraform.tfvars"
            cp terraform.tfvars.example terraform.tfvars
            print_warning "Please edit terraform.tfvars with your actual values"
            print_warning "Required: gcp_project_id, gcp_node_service_account"
            exit 1
        else
            print_error "terraform.tfvars.example not found"
            exit 1
        fi
    fi
    
    terraform init -upgrade
    
    print_success "Terraform initialized"
}

plan_infrastructure() {
    print_info "Planning infrastructure deployment..."
    
    cd "${ROOT_DIR}/terraform/environments/${ENVIRONMENT}"
    
    terraform plan -out=tfplan
    
    print_success "Terraform plan complete"
}

apply_infrastructure() {
    print_info "Deploying infrastructure..."
    
    cd "${ROOT_DIR}/terraform/environments/${ENVIRONMENT}"
    
    if [ "$ENVIRONMENT" == "prod" ]; then
        print_warning "You are about to deploy to PRODUCTION"
        read -p "Are you sure? (yes/no): " -r
        if [[ ! $REPLY =~ ^yes$ ]]; then
            print_info "Deployment cancelled"
            exit 0
        fi
    fi
    
    terraform apply tfplan
    
    print_success "Infrastructure deployed"
}

configure_kubernetes() {
    print_info "Configuring Kubernetes access..."
    
    # EKS
    print_info "Updating kubeconfig for EKS..."
    aws eks update-kubeconfig \
        --name "${PROJECT_NAME}-${ENVIRONMENT}-eks" \
        --region "${AWS_REGION}"
    
    # GKE
    print_info "Updating kubeconfig for GKE..."
    gcloud container clusters get-credentials \
        "${PROJECT_NAME}-${ENVIRONMENT}-gke" \
        --region "${GCP_REGION}"
    
    print_success "Kubernetes access configured"
}

deploy_monitoring() {
    print_info "Deploying monitoring stack..."
    
    # Add Helm repos
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update
    
    # Install Prometheus operator
    helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
        -f "${ROOT_DIR}/kubernetes/helm-charts/prometheus-values.yaml" \
        -n monitoring --create-namespace \
        --wait
    
    print_success "Monitoring stack deployed"
}

show_outputs() {
    print_info "Infrastructure outputs:"
    
    cd "${ROOT_DIR}/terraform/environments/${ENVIRONMENT}"
    terraform output
}

main() {
    echo ""
    echo "╔═══════════════════════════════════════════════════════╗"
    echo "║    Multi-Cloud Platform Bootstrap Script             ║"
    echo "║    Environment: ${ENVIRONMENT}                              ║"
    echo "╚═══════════════════════════════════════════════════════╝"
    echo ""
    
    # Validation
    if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
        print_error "Invalid environment: $ENVIRONMENT"
        print_info "Usage: $0 [dev|staging|prod]"
        exit 1
    fi
    
    # Steps
    check_prerequisites
    check_aws_credentials
    check_gcp_credentials
    setup_backend
    initialize_terraform
    plan_infrastructure
    
    # Confirm before apply
    echo ""
    print_warning "Review the plan above before proceeding"
    read -p "Continue with deployment? (yes/no): " -r
    echo ""
    
    if [[ $REPLY =~ ^yes$ ]]; then
        apply_infrastructure
        configure_kubernetes
        
        if [ "$ENVIRONMENT" == "dev" ]; then
            deploy_monitoring
        fi
        
        show_outputs
        
        echo ""
        print_success "Bootstrap complete!"
        echo ""
        print_info "Next steps:"
        print_info "1. Deploy application: kubectl apply -f kubernetes/base/"
        print_info "2. Access Grafana: make port-forward-grafana"
        print_info "3. View cluster info: kubectl get nodes"
        echo ""
    else
        print_info "Deployment cancelled"
    fi
}

# Run main function
main
