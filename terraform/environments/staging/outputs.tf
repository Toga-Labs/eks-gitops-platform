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

output "private_subnet_ids" {
  description = "IDs of the private subnets"
  value       = module.platform.private_subnet_ids
}