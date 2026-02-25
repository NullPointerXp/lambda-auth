terraform {
  backend "s3" {
    bucket  = "tf-state-lambda-siaes"
    key     = "siaes/prod/terraform.tfstate"
    region  = "us-east-1"
    profile = "conta-pessoal"
  }
}
