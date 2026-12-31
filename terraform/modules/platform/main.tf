module "vpc" {
  source  = "terraform-aws-modules/vpc/aws"
  version = "6.7.3"

  name = "eks-gitops-vpc"
  cidr = "10.0.0.0/16"

  azs = ["eu-west-2a", "eu-west-2b"]

  private_subnets = [
    "10.0.1.0/24",
    "10.0.2.0/24"
  ]

  public_subnets = [
    "10.0.101.0/24",
    "10.0.102.0/24"
  ]

  # Development environment: use one NAT Gateway to reduce costs.
  # Production environments: use one NAT Gateway per AZ for high availability.

  enable_nat_gateway = true
  single_nat_gateway = true
  # one_nat_gateway_per_az = true

  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}


################################### eks ########################

# EKS Kubernetes cluster
module "eks" {
  source  = "terraform-aws-modules/eks/aws"
  version = "21.29.0"

  name               = var.cluster_name
  kubernetes_version = var.kubernetes_version

  vpc_id     = module.vpc.vpc_id
  subnet_ids = module.vpc.private_subnets

  endpoint_public_access                   = true
  endpoint_private_access                  = true
  enable_cluster_creator_admin_permissions = true
  endpoint_public_access_cidrs = var.cluster_endpoint_public_access_cidrs

  # Grant the configured developer IAM identity cluster-wide Kubernetes administrator access.
  access_entries = {
    developer = {
      principal_arn = var.developer_iam_arn

      policy_associations = {
        admin = {
          policy_arn = "arn:aws:eks::aws:cluster-access-policy/AmazonEKSClusterAdminPolicy"

          access_scope = {
            type = "cluster"
          }
        }
      }
    }
  }


  # Install essential Kubernetes networking and identity add-ons.
  addons = {
    coredns = {}

    eks-pod-identity-agent = {
      before_compute = true
    }

    kube-proxy = {}

    vpc-cni = {
      before_compute = true

      configuration_values = jsonencode({
        enableNetworkPolicy = "true"
      })

    }

    aws-ebs-csi-driver = {
      pod_identity_association = [
        {
          role_arn        = aws_iam_role.ebs_csi.arn
          service_account = "ebs-csi-controller-sa"
        }
      ]
    }

  }

  # One worker node to keep development costs down.
  # Production should use multiple nodes across Availability Zones.
  eks_managed_node_groups = {
    main = {
      instance_types = var.instance_types
      capacity_type  = "SPOT"
      min_size       = var.min_size
      max_size       = var.max_size
      desired_size   = var.desired_size
    }
  }

  tags = {
    Project     = "eks-gitops-platform"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }

}
