terraform {
  backend "s3" {
    bucket  = "tfstate-fiap-788027593355"
    key     = "lambda-auth/terraform.tfstate"
    region  = "us-east-1"
    profile = "default"
  }
}