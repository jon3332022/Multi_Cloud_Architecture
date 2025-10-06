# ========================================
# Terraform Backend Configuration - AWS (Dev Environment)
# ========================================
# This file configures remote state storage in S3 with DynamoDB locking
# Backend configuration cannot use variables, so values must be hardcoded
# or provided via backend-config flags during terraform init

terraform {
  backend "s3" {
    # S3 bucket for storing Terraform state
    bucket = "your-project-terraform-state-dev"
    
    # Path within bucket
    key = "dev/terraform.tfstate"
    
    # AWS region
    region = "us-east-1"
    
    # DynamoDB table for state locking
    dynamodb_table = "terraform-state-lock-dev"
    
    # Enable encryption at rest
    encrypt = true
    
    # KMS key for encryption (optional, uses AWS managed key if not specified)
    # kms_key_id = "arn:aws:kms:us-east-1:ACCOUNT_ID:key/KEY_ID"
    
    # Enable versioning for state file rollback
    # Note: Versioning must be enabled on the S3 bucket itself
    
    # Workspace configuration
    workspace_key_prefix = "workspaces"
  }
}

# ========================================
# Backend Initialization Instructions
# ========================================
# 
# 1. Create S3 bucket for state:
#    aws s3api create-bucket \
#      --bucket your-project-terraform-state-dev \
#      --region us-east-1
#
# 2. Enable versioning:
#    aws s3api put-bucket-versioning \
#      --bucket your-project-terraform-state-dev \
#      --versioning-configuration Status=Enabled
#
# 3. Enable encryption:
#    aws s3api put-bucket-encryption \
#      --bucket your-project-terraform-state-dev \
#      --server-side-encryption-configuration '{
#        "Rules": [{
#          "ApplyServerSideEncryptionByDefault": {
#            "SSEAlgorithm": "AES256"
#          }
#        }]
#      }'
#
# 4. Block public access:
#    aws s3api put-public-access-block \
#      --bucket your-project-terraform-state-dev \
#      --public-access-block-configuration \
#        BlockPublicAcls=true,IgnorePublicAcls=true,\
#        BlockPublicPolicy=true,RestrictPublicBuckets=true
#
# 5. Create DynamoDB table for locking:
#    aws dynamodb create-table \
#      --table-name terraform-state-lock-dev \
#      --attribute-definitions AttributeName=LockID,AttributeType=S \
#      --key-schema AttributeName=LockID,KeyType=HASH \
#      --billing-mode PAY_PER_REQUEST \
#      --region us-east-1
#
# 6. Initialize Terraform:
#    terraform init
