# ========================================
# AWS KMS Module - Encryption Keys
# ========================================

locals {
  common_tags = merge(
    var.common_tags,
    {
      Module      = "aws-kms"
      ManagedBy   = "terraform"
      Environment = var.environment
    }
  )
}

# KMS Key for EKS
resource "aws_kms_key" "eks" {
  description             = "KMS key for EKS cluster ${var.cluster_name} encryption"
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name    = "${var.cluster_name}-eks-key"
      Purpose = "EKS-Encryption"
    }
  )
}

resource "aws_kms_alias" "eks" {
  name          = "alias/${var.cluster_name}-eks"
  target_key_id = aws_kms_key.eks.key_id
}

# KMS Key for RDS
resource "aws_kms_key" "rds" {
  count = var.create_rds_key ? 1 : 0

  description             = "KMS key for RDS encryption - ${var.environment}"
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name    = "${var.project_name}-${var.environment}-rds-key"
      Purpose = "RDS-Encryption"
    }
  )
}

resource "aws_kms_alias" "rds" {
  count = var.create_rds_key ? 1 : 0

  name          = "alias/${var.project_name}-${var.environment}-rds"
  target_key_id = aws_kms_key.rds[0].key_id
}

# KMS Key for S3
resource "aws_kms_key" "s3" {
  count = var.create_s3_key ? 1 : 0

  description             = "KMS key for S3 encryption - ${var.environment}"
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name    = "${var.project_name}-${var.environment}-s3-key"
      Purpose = "S3-Encryption"
    }
  )
}

resource "aws_kms_alias" "s3" {
  count = var.create_s3_key ? 1 : 0

  name          = "alias/${var.project_name}-${var.environment}-s3"
  target_key_id = aws_kms_key.s3[0].key_id
}

# KMS Key for Secrets Manager
resource "aws_kms_key" "secrets" {
  count = var.create_secrets_key ? 1 : 0

  description             = "KMS key for Secrets Manager - ${var.environment}"
  deletion_window_in_days = var.deletion_window_in_days
  enable_key_rotation     = true

  tags = merge(
    local.common_tags,
    {
      Name    = "${var.project_name}-${var.environment}-secrets-key"
      Purpose = "Secrets-Encryption"
    }
  )
}

resource "aws_kms_alias" "secrets" {
  count = var.create_secrets_key ? 1 : 0

  name          = "alias/${var.project_name}-${var.environment}-secrets"
  target_key_id = aws_kms_key.secrets[0].key_id
}

# KMS Key Policy for EKS
resource "aws_kms_key_policy" "eks" {
  key_id = aws_kms_key.eks.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid    = "Enable IAM User Permissions"
        Effect = "Allow"
        Principal = {
          AWS = "arn:aws:iam::${data.aws_caller_identity.current.account_id}:root"
        }
        Action   = "kms:*"
        Resource = "*"
      },
      {
        Sid    = "Allow EKS to use the key"
        Effect = "Allow"
        Principal = {
          Service = "eks.amazonaws.com"
        }
        Action = [
          "kms:Decrypt",
          "kms:DescribeKey"
        ]
        Resource = "*"
      }
    ]
  })
}

data "aws_caller_identity" "current" {}
