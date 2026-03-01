terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

provider "aws" {
  region  = var.aws_region
  profile = var.aws_profile
}

data "aws_caller_identity" "current" {}

locals {
  s3_artifact_key = "prod/lambda-auth.jar"
}

# Bucket S3 para artefatos (compartilhado entre ambientes)
module "s3_artifacts" {
  source = "../../modules/s3-artifacts"

  bucket_name  = "${var.project_name}-artifacts"
  artifact_key = local.s3_artifact_key

  tags = var.common_tags
}

# IAM Role para as Lambdas
module "iam_lambda" {
  source = "../../modules/iam-lambda"

  role_name         = "${var.project_name}-lambda-role"
  s3_bucket_arn     = module.s3_artifacts.bucket_arn
  enable_vpc_access = true

  tags = var.common_tags
}

# Remote state do infra-app (VPC, subnets, EKS)
data "terraform_remote_state" "infra_app" {
  backend = "s3"

  config = {
    bucket  = "tf-state-backend-siaes"
    key     = "siaes/prod/terraform.tfstate"
    region  = "us-east-1"
    profile = var.aws_profile
  }
}

# Remote state do infra-db (RDS, security group)
data "terraform_remote_state" "infra_db" {
  backend = "s3"

  config = {
    bucket  = "tfstate-infra-db"
    key     = "terraform-state/rds-db-prod.tfstate"
    region  = "us-east-1"
    profile = var.aws_profile
  }
}

# ALB do app-siaes (criado pelo AWS Load Balancer Controller via Ingress)
data "aws_lb" "siaes" {
  tags = {
    "elbv2.k8s.aws/cluster" = data.terraform_remote_state.infra_app.outputs.cluster_name
    "ingress.k8s.aws/stack"  = "default/siaes-api-ingress"
  }
}

data "aws_lb_listener" "siaes" {
  load_balancer_arn = data.aws_lb.siaes.arn
  port              = 80
}

# Lambda 1: JWT Authorizer
module "jwt_authorizer" {
  source = "../../modules/lambda"

  function_name = "${var.project_name}-jwt-authorizer"
  handler       = "br.com.challenge.authorizer.App::handleRequest"
  role_arn      = module.iam_lambda.role_arn
  s3_bucket     = module.s3_artifacts.bucket_id
  s3_key        = local.s3_artifact_key

  environment_variables = {
    JWT_SECRET = var.jwt_secret
  }

  tags = merge(var.common_tags, {
    Environment = "prod"
    Function    = "jwt-authorizer"
  })
}

# Lambda 2: Authenticate (VPC + DB)
module "auth" {
  source = "../../modules/lambda"

  function_name = "${var.project_name}-authenticate"
  handler       = "br.com.challenge.auth.AuthHandler::handleRequest"
  role_arn      = module.iam_lambda.role_arn
  s3_bucket     = module.s3_artifacts.bucket_id
  s3_key        = local.s3_artifact_key

  vpc_config = {
    security_group_ids = [data.terraform_remote_state.infra_db.outputs.rds_security_group_id]
    subnet_ids         = data.terraform_remote_state.infra_app.outputs.private_subnets
  }

  environment_variables = {
    JWT_SECRET  = var.jwt_secret
    DB_HOST     = data.terraform_remote_state.infra_db.outputs.rds_address
    DB_PORT     = tostring(data.terraform_remote_state.infra_db.outputs.rds_port)
    DB_NAME     = data.terraform_remote_state.infra_db.outputs.rds_database_name
    DB_USER     = var.db_user
    DB_PASSWORD = var.db_password
  }

  tags = merge(var.common_tags, {
    Environment = "prod"
    Function    = "authenticate"
  })
}

# API Gateway HTTP API
module "api_gateway" {
  source = "../../modules/api-gateway"

  api_name   = "${var.project_name}-api"
  stage_name = "Prod"

  routes = {
    authenticate = {
      route_key            = "POST /authenticate"
      lambda_invoke_arn    = module.auth.invoke_arn
      lambda_function_name = module.auth.function_name
    }
  }

  authorizer_lambda_invoke_arn    = module.jwt_authorizer.invoke_arn
  authorizer_lambda_function_name = module.jwt_authorizer.function_name

  vpc_link_subnet_ids         = data.terraform_remote_state.infra_app.outputs.private_subnets
  vpc_link_security_group_ids = [data.terraform_remote_state.infra_app.outputs.cluster_security_group_id]
  proxy_target_url            = data.aws_lb_listener.siaes.arn

  tags = merge(var.common_tags, {
    Environment = "prod"
  })
}
