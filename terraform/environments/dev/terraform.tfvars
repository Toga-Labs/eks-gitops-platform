environment        = "dev"
cluster_name       = "eks-gitops-dev"
kubernetes_version = "1.37"

instance_types = ["t3.large"]

desired_size = 1
min_size     = 1
max_size     = 1