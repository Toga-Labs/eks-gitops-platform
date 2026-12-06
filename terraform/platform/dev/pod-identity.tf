resource "aws_eks_pod_identity_association" "external_secrets" {
  cluster_name    = data.terraform_remote_state.infrastructure.outputs.cluster_name
  namespace       = "external-secrets"
  service_account = "external-secrets"

  role_arn = "arn:aws:iam::913103947318:role/external-secrets-read-github-app-secret"
}
