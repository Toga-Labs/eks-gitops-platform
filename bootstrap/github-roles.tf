
resource "aws_iam_role" "github_actions_app" {
  name = "eks-gitops-dev-github-actions-app-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = aws_iam_openid_connect_provider.github_actions.arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = "repo:Toga-Labs@230755007/eks-gitops-platform@1453905200:ref:refs/heads/main"
        }
      }
    }]
  })

  tags = {
    Project   = "eks-gitops-platform"
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role" "github_actions_terraform_plan" {
  name = "eks-gitops-dev-github-actions-terraform-plan-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"

    Statement = [{
      Effect = "Allow"

      Principal = {
        Federated = aws_iam_openid_connect_provider.github_actions.arn
      }

      Action = "sts:AssumeRoleWithWebIdentity"

      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"

          "token.actions.githubusercontent.com:sub" = [
            "repo:Toga-Labs@230755007/eks-gitops-platform@1453905200:ref:refs/heads/main",
            "repo:Toga-Labs@230755007/eks-gitops-platform@1453905200:environment:dev"
          ]
        }
      }
    }]
  })

  tags = {
    Project   = "eks-gitops-platform"
    ManagedBy = "Terraform"
  }
}

resource "aws_iam_role_policy" "github_actions_app_ecr" {
  name = "github-actions-ecr-push"
  role = aws_iam_role.github_actions_app.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecr:GetAuthorizationToken"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:CompleteLayerUpload",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = [
          "arn:aws:ecr:eu-west-2:913103947318:repository/eks-gitops-dev-backend",
          "arn:aws:ecr:eu-west-2:913103947318:repository/eks-gitops-dev-frontend"
        ]
      }
    ]
  })
}

# Allow GitHub Actions Terraform role to access infrastructure and platform
# state files and state locks for dev, staging and production environments.
resource "aws_iam_role_policy" "github_actions_terraform_state" {
  name = "github-actions-terraform-state"
  role = aws_iam_role.github_actions_terraform_plan.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        # Allow Terraform to list objects in the state folders.
        Effect = "Allow"
        Action = [
          "s3:ListBucket"
        ]
        Resource = "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318"

        Condition = {
          StringLike = {
            "s3:prefix" = [
              "dev/",
              "dev/*",
              "platform/dev/",
              "platform/dev/*",
              "staging/",
              "staging/*",
              "prod/",
              "prod/*"
            ]
          }
        }
      },
      {
        # Allow Terraform to read and write the state files.
        # Deletion of state files is not permitted.
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject"
        ]
        Resource = [
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/dev/terraform.tfstate",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/platform/dev/terraform.tfstate",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/staging/terraform.tfstate",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/prod/terraform.tfstate"
        ]
      },
      {
        # Allow Terraform to create, read and release state locks.
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = [
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/dev/terraform.tfstate.tflock",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/platform/dev/terraform.tfstate.tflock",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/staging/terraform.tfstate.tflock",
          "arn:aws:s3:::toga-eks-gitops-tfstate-913103947318/prod/terraform.tfstate.tflock"
        ]
      },
      {
        # Allow Terraform to inspect the IAM role used by this workflow.
        Effect = "Allow"
        Action = [
          "iam:GetRole"
        ]
        Resource = aws_iam_role.github_actions_terraform_plan.arn
      },
      {
        # Allow Terraform to read the EKS optimized AMI release version.
        Effect = "Allow"
        Action = [
          "ssm:GetParameter"
        ]
        Resource = "arn:aws:ssm:eu-west-2::parameter/aws/service/eks/optimized-ami/1.37/amazon-linux-2023/x86_64/standard/recommended/release_version"
      }
    ]
  })
}

# Temporary AdministratorAccess for this environment.
# Deliberate learning-lab trade-off; not suitable for production.
# Replace with a tested least-privilege policy before production use.
resource "aws_iam_role_policy_attachment" "github_actions_terraform_admin" {
  role       = aws_iam_role.github_actions_terraform_plan.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}
