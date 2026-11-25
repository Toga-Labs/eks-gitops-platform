data "terraform_remote_state" "infrastructure" {
  backend = "s3"

  config = {
    bucket = "toga-eks-gitops-tfstate-913103947318"
    key    = "dev/terraform.tfstate"
    region = "eu-west-2"
  }
}
