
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

output "db_instance_address" {
  description = "Address of the RDS instance"
  value       = module.platform.db_instance_address
}

output "db_instance_port" {
  description = "Port of the RDS instance"
  value       = module.platform.db_instance_port
}

output "db_instance_name" {
  description = "Name of the RDS database"
  value       = module.platform.db_instance_name
}

output "db_instance_master_user_secret_arn" {
  description = "ARN of the RDS master user secret"
  value       = module.platform.db_instance_master_user_secret_arn
}

output "application_db_username" {
  description = "Database username used by the application"
  value       = module.platform.application_db_username
}

output "s3_bucket_name" {
  description = "S3 bucket for incident attachments"
  value       = module.platform.s3_bucket_name
}

output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data for the EKS cluster"
  value       = module.platform.cluster_certificate_authority_data
}