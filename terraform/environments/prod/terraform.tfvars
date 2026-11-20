environment        = "prod"
kubernetes_version = "1.37"
cluster_name       = "eks-gitops-prod"

instance_types = ["t3.large"]

desired_size = 3
min_size     = 3
max_size     = 3