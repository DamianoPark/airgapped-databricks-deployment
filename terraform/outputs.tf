################################################################################
# Workspace
################################################################################

output "workspace_url" {
  description = "Databricks workspace URL"
  value       = databricks_mws_workspaces.this.workspace_url
}

output "workspace_id" {
  description = "Databricks workspace ID"
  value       = databricks_mws_workspaces.this.workspace_id
}

################################################################################
# Network
################################################################################

output "vpc_id" {
  description = "VPC ID"
  value       = module.vpc.vpc_id
}

output "compute_subnet_ids" {
  description = "Compute subnet IDs"
  value       = module.vpc.private_subnets
}

output "privatelink_subnet_ids" {
  description = "PrivateLink subnet IDs"
  value       = aws_subnet.privatelink[*].id
}

################################################################################
# VPC Endpoints
################################################################################

output "vpce_ids" {
  description = "VPC Endpoint IDs"
  value = {
    s3        = aws_vpc_endpoint.s3.id
    sts       = aws_vpc_endpoint.sts.id
    kinesis   = aws_vpc_endpoint.kinesis.id
    workspace = aws_vpc_endpoint.workspace.id
    relay     = aws_vpc_endpoint.relay.id
    frontend  = aws_vpc_endpoint.frontend.id
  }
}

################################################################################
# KMS
################################################################################

output "kms_key_arns" {
  description = "KMS Key ARNs"
  value = {
    workspace_storage = aws_kms_key.workspace_storage.arn
    managed_services  = aws_kms_key.managed_services.arn
    unity_catalog     = aws_kms_key.unity_catalog.arn
  }
}

################################################################################
# S3
################################################################################

output "s3_bucket_names" {
  description = "S3 bucket names"
  value = {
    root           = aws_s3_bucket.root.id
    unity_catalog  = aws_s3_bucket.unity_catalog.id
  }
}

################################################################################
# IAM
################################################################################

output "cross_account_role_arn" {
  description = "Cross-account IAM role ARN"
  value       = aws_iam_role.cross_account.arn
}

output "unity_catalog_role_arn" {
  description = "Unity Catalog IAM role ARN"
  value       = aws_iam_role.unity_catalog.arn
}

################################################################################
# Bastion
################################################################################

output "bastion_instance_id" {
  description = "Bastion EC2 instance ID (SSM: aws ssm start-session --target <id>)"
  value       = aws_instance.bastion.id
}

output "bastion_public_ip" {
  description = "Bastion public IP"
  value       = aws_instance.bastion.public_ip
}
