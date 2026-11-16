
# Retrieve the current AWS region
data "aws_region" "current" {}

# Retrieve the AWS account ID
data "aws_caller_identity" "current" {}


########################## GitHub Actions OIDC Identity Provider ##########################

resource "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"

  client_id_list = [
    "sts.amazonaws.com"
  ]
}


########################## IAM role for GitHub Actions CI/CD ##########################

resource "aws_iam_role" "github_actions" {
  name = "${var.cluster_name}-github-actions-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Federated = aws_iam_openid_connect_provider.github.arn
        }

        Action = "sts:AssumeRoleWithWebIdentity"

        Condition = {
          StringEquals = {
            "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
            "token.actions.githubusercontent.com:sub" = "repo:Toga-Labs/eks-gitops-platform:ref:refs/heads/main"
          }
        }
      }
    ]
  })

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}


########################## Allow GitHub Actions to push images to ECR ##########################

resource "aws_iam_role_policy" "github_actions_ecr" {
  name = "${var.cluster_name}-github-actions-ecr"
  role = aws_iam_role.github_actions.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"

        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:InitiateLayerUpload",
          "ecr:UploadLayerPart",
          "ecr:CompleteLayerUpload",
          "ecr:PutImage"
        ]

        Resource = [
          aws_ecr_repository.frontend.arn,
          aws_ecr_repository.backend.arn
        ]
      }
    ]
  })
}


########################## IAM role for the incident management backend ##########################

resource "aws_iam_role" "backend" {
  name = "${var.cluster_name}-backend-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Principal = {
          Service = "pods.eks.amazonaws.com"
        }

        Action = [
          "sts:AssumeRole",
          "sts:TagSession"
        ]
      }
    ]
  })

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}


########################## Allow the backend to authenticate to PostgreSQL using IAM ##########################

resource "aws_iam_role_policy" "backend_rds" {
  name = "${var.cluster_name}-backend-rds-connect"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "rds-db:connect"
        ]

        Resource = "arn:aws:rds-db:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:dbuser:${module.postgres.db_instance_resource_id}/incident_app"
      }
    ]
  })
}


########################## Allow the backend to manage incident attachments in S3 ##########################

resource "aws_iam_role_policy" "backend_s3" {
  name = "${var.cluster_name}-backend-s3-access"
  role = aws_iam_role.backend.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"

        Action = [
          "s3:PutObject",
          "s3:GetObject",
          "s3:DeleteObject"
        ]

        Resource = "${aws_s3_bucket.attachments.arn}/*"
      }
    ]
  })
}


########################## Associate the backend service account with its IAM role ##########################

resource "aws_eks_pod_identity_association" "backend" {
  cluster_name    = module.eks.cluster_name
  namespace       = "incident-management"
  service_account = "incident-backend"
  role_arn        = aws_iam_role.backend.arn
}
