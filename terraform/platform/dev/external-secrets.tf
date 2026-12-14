
resource "helm_release" "external_secrets" {
  name       = "external-secrets"
  repository = "https://charts.external-secrets.io"
  chart      = "external-secrets"
  version    = "2.15.0"

  namespace        = "external-secrets"
  create_namespace = true

  wait    = false
  timeout = 900
  atomic  = true

  values = [
    yamlencode({
      serviceAccount = {
        create = true
        name   = "external-secrets"
      }
    })
  ]
  depends_on = [
    aws_eks_pod_identity_association.external_secrets
  ]
}
