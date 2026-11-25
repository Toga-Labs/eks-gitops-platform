terraform {
  backend "s3" {
    bucket       = "toga-eks-gitops-tfstate-913103947318"
    key          = "platform/dev/terraform.tfstate"
    region       = "eu-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
