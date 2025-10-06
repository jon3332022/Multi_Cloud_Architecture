# ========================================
# AWS KMS Module - Outputs
# ========================================

output "eks_kms_key_id" {
  description = "ID of the EKS KMS key"
  value       = aws_kms_key.eks.key_id
}

output "eks_kms_key_arn" {
  description = "ARN of the EKS KMS key"
  value       = aws_kms_key.eks.arn
}

output "rds_kms_key_id" {
  description = "ID of the RDS KMS key"
  value       = var.create_rds_key ? aws_kms_key.rds[0].key_id : null
}

output "rds_kms_key_arn" {
  description = "ARN of the RDS KMS key"
  value       = var.create_rds_key ? aws_kms_key.rds[0].arn : null
}

output "s3_kms_key_id" {
  description = "ID of the S3 KMS key"
  value       = var.create_s3_key ? aws_kms_key.s3[0].key_id : null
}

output "s3_kms_key_arn" {
  description = "ARN of the S3 KMS key"
  value       = var.create_s3_key ? aws_kms_key.s3[0].arn : null
}

output "secrets_kms_key_id" {
  description = "ID of the Secrets Manager KMS key"
  value       = var.create_secrets_key ? aws_kms_key.secrets[0].key_id : null
}

output "secrets_kms_key_arn" {
  description = "ARN of the Secrets Manager KMS key"
  value       = var.create_secrets_key ? aws_kms_key.secrets[0].arn : null
}
