# IAM role for database bootstrap Job
resource "aws_iam_role" "database_bootstrap" {
  name = "eks-gitops-dev-database-bootstrap-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "pods.eks.amazonaws.com"
      }
      Action = [
        "sts:AssumeRole",
        "sts:TagSession"
      ]
    }]
  })

  tags = {
    Name        = "eks-gitops-dev-database-bootstrap-role"
    Environment = "dev"
    ManagedBy   = "Terraform"
  }
}

# Permissions for the database bootstrap Job
resource "aws_iam_role_policy" "database_bootstrap_secret" {
  name = "database-bootstrap-read-rds-master-secret"
  role = aws_iam_role.database_bootstrap.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "secretsmanager:GetSecretValue"
        ]
        Resource = data.terraform_remote_state.infrastructure.outputs.db_instance_master_user_secret_arn
      },
      {
        Effect = "Allow"
        Action = [
          "rds:DescribeDBInstances"
        ]
        Resource = "*"
      }
    ]
  })
}

# Associate the IAM role with the Kubernetes service account
resource "aws_eks_pod_identity_association" "database_bootstrap" {
  cluster_name    = data.terraform_remote_state.infrastructure.outputs.cluster_name
  namespace       = "database"
  service_account = "database-bootstrap"
  role_arn        = aws_iam_role.database_bootstrap.arn
}