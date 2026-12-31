variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "cluster_name" {
  description = "Name of the EKS cluster"
  type        = string
}

variable "kubernetes_version" {
  description = "Kubernetes version for EKS"
  type        = string
}

variable "instance_types" {
  description = "EC2 instance types for EKS worker nodes"
  type        = list(string)
}

variable "desired_size" {
  description = "Desired number of worker nodes"
  type        = number

  validation {
    condition     = var.desired_size >= 1
    error_message = "At least one worker node is required."
  }
}

variable "min_size" {
  description = "Minimum number of worker nodes"
  type        = number
}

variable "max_size" {
  description = "Maximum number of worker nodes"
  type        = number
}

variable "developer_iam_arn" {
  description = "IAM user or role ARN granted developer access to the EKS cluster"
  type        = string
}

variable "cluster_endpoint_public_access_cidrs" {
  description = "CIDR ranges allowed to access the EKS public API endpoint"
  type        = list(string)

  validation {
    condition     = length(var.cluster_endpoint_public_access_cidrs) > 0
    error_message = "At least one allowed CIDR range must be specified."
  }
}
