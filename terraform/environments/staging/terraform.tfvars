environment        = "staging"
cluster_name       = "eks-gitops-staging"
kubernetes_version = "1.37"

instance_types = ["t3.large"]

desired_size = 2
min_size     = 2
max_size     = 2