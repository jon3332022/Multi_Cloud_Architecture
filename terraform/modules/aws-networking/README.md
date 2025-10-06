# AWS Networking Module

This module creates a production-ready VPC with public and private subnets across multiple availability zones, NAT gateways, and VPC flow logs.

## Features

- **Multi-AZ VPC**: Subnets across multiple availability zones for high availability
- **Public/Private Subnets**: Proper network segmentation
- **NAT Gateways**: One per AZ for high availability
- **VPC Flow Logs**: Network traffic monitoring via CloudWatch
- **EKS Ready**: Proper subnet tagging for EKS integration
- **Security**: Private subnets with controlled internet access

## Usage

```hcl
module "aws_networking" {
  source = "../../modules/aws-networking"

  project_name       = "my-project"
  environment        = "dev"
  vpc_cidr          = "10.0.0.0/16"
  availability_zones = ["us-east-1a", "us-east-1b", "us-east-1c"]
  
  public_subnet_cidrs  = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
  private_subnet_cidrs = ["10.0.11.0/24", "10.0.12.0/24", "10.0.13.0/24"]
  
  cluster_name         = "my-project-dev-eks"
  enable_nat_gateway   = true
  enable_flow_logs     = true
  
  common_tags = {
    Owner      = "platform-team"
    CostCenter = "engineering"
    Project    = "multi-cloud-platform"
  }
}
```

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| project_name | Name of the project | string | - | yes |
| environment | Environment name (dev, staging, prod) | string | - | yes |
| vpc_cidr | CIDR block for VPC | string | "10.0.0.0/16" | no |
| availability_zones | List of availability zones | list(string) | - | yes |
| public_subnet_cidrs | CIDR blocks for public subnets | list(string) | - | yes |
| private_subnet_cidrs | CIDR blocks for private subnets | list(string) | - | yes |
| cluster_name | Name of the EKS cluster | string | - | yes |
| enable_nat_gateway | Enable NAT Gateway | bool | true | no |
| enable_flow_logs | Enable VPC Flow Logs | bool | true | no |
| flow_logs_retention_days | Flow logs retention in days | number | 30 | no |
| common_tags | Common tags for all resources | map(string) | {} | no |

## Outputs

| Name | Description |
|------|-------------|
| vpc_id | ID of the VPC |
| vpc_cidr | CIDR block of the VPC |
| public_subnet_ids | IDs of public subnets |
| private_subnet_ids | IDs of private subnets |
| nat_gateway_ips | Elastic IPs of NAT Gateways |
| internet_gateway_id | ID of the Internet Gateway |

## Cost Considerations

- **NAT Gateways**: ~$0.045/hour per gateway + data processing charges
- **VPC Flow Logs**: CloudWatch Logs storage and ingestion charges
- Consider single NAT Gateway for dev environments to reduce costs

## Security Best Practices

1. Private subnets for workloads, public subnets only for load balancers
2. VPC Flow Logs enabled for audit and security monitoring
3. Proper subnet tagging for Kubernetes integration
4. DNS hostname resolution enabled for service discovery
