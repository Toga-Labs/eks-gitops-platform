
# EKS module outputs

output "cluster_name" {
  description = "Name of the EKS cluster"
  value       = module.eks.cluster_name
}

output "cluster_endpoint" {
  description = "EKS cluster API endpoint"
  value       = module.eks.cluster_endpoint
}


# VPC module outputs

output "vpc_id" {
  description = "ID of the VPC"
  value       = module.vpc.vpc_id
}

output "private_subnets" {
  description = "IDs of the private subnets"
  value       = module.vpc.private_subnets
}


# RDS module outputs

output "db_instance_address" {
  description = "Address of the RDS instance"
  value       = module.postgres.db_instance_address
}

output "db_instance_port" {
  description = "Port of the RDS instance"
  value       = module.postgres.db_instance_port
}

output "db_instance_name" {
  description = "Name of the RDS database"
  value       = module.postgres.db_instance_name
}

output "db_instance_master_user_secret_arn" {
  description = "ARN of the RDS master user secret"
  value       = module.postgres.db_instance_master_user_secret_arn
}


# Application-specific output

output "application_db_username" {
  description = "Database username used by the application"
  value       = "incident_app"
}

output "s3_bucket_name" {
  description = "Name of the S3 bucket for incident attachments"
  value       = aws_s3_bucket.attachments.bucket
}

output "cluster_certificate_authority_data" {
  description = "Base64 encoded certificate data for the EKS cluster"
  value       = module.eks.cluster_certificate_authority_data
}
