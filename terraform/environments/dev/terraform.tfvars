environment        = "dev"
cluster_name       = "eks-gitops-dev"
kubernetes_version = "1.37"
developer_iam_arn  = "arn:aws:iam::913103947318:user/trukazz"

instance_types = ["t3.large"]

desired_size = 1
min_size     = 1
max_size     = 1