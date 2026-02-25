# Account
output "account_id" {
  description = "ID da conta AWS"
  value       = data.aws_caller_identity.current.account_id
}

# Referências do remote state (para visibilidade)
output "infra_app_vpc_id" {
  description = "VPC ID obtida do infra-app"
  value       = data.terraform_remote_state.infra_app.outputs.vpc_id
}

output "infra_db_rds_endpoint" {
  description = "Endpoint do RDS obtido do infra-db"
  value       = data.terraform_remote_state.infra_db.outputs.rds_address
}

# S3 Outputs (usado pelo CI/CD)
output "artifacts_bucket" {
  description = "Nome do bucket S3 de artefatos"
  value       = module.s3_artifacts.bucket_id
}

# Lambda Outputs
output "jwt_authorizer_lambda_name" {
  description = "Nome da Lambda JWT Authorizer"
  value       = module.jwt_authorizer.function_name
}

output "jwt_authorizer_lambda_arn" {
  description = "ARN da Lambda JWT Authorizer"
  value       = module.jwt_authorizer.function_arn
}

output "auth_lambda_name" {
  description = "Nome da Lambda Authenticate"
  value       = module.auth.function_name
}

output "auth_lambda_arn" {
  description = "ARN da Lambda Authenticate"
  value       = module.auth.function_arn
}

# API Gateway Outputs
output "api_url" {
  description = "URL de invocação da API Gateway"
  value       = module.api_gateway.api_url
}
