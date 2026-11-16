
output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.platform.cluster_name
}

output "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = module.platform.cluster_endpoint
}

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.platform.vpc_id
}

output "private_subnets" {
  description = "IDs of the private subnets"
  value       = module.platform.private_subnets
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for incident attachments"
  value       = module.platform.s3_bucket_name
}

output "github_actions_role_arn" {
  description = "ARN of the IAM role used by GitHub Actions"
  value       = module.platform.github_actions_role_arn
}
