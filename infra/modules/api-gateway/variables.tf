variable "api_name" {
  description = "Nome da API Gateway HTTP API"
  type        = string
}

variable "stage_name" {
  description = "Nome do stage (ex: Prod, Dev)"
  type        = string
  default     = "Prod"
}

variable "routes" {
  description = "Mapa de rotas com integração Lambda"
  type = map(object({
    route_key            = string
    lambda_invoke_arn    = string
    lambda_function_name = string
  }))
}

variable "authorizer_lambda_invoke_arn" {
  description = "ARN de invocação da Lambda jwt-authorizer"
  type        = string
}

variable "authorizer_lambda_function_name" {
  description = "Nome da Lambda jwt-authorizer"
  type        = string
}

variable "vpc_link_subnet_ids" {
  description = "IDs das subnets privadas para o VPC Link"
  type        = list(string)
}

variable "vpc_link_security_group_ids" {
  description = "IDs dos security groups para o VPC Link"
  type        = list(string)
  default     = []
}

variable "proxy_target_url" {
  description = "URL do ALB interno do app-siaes (ex: http://internal-siaes-xxx.elb.amazonaws.com)"
  type        = string
}

variable "tags" {
  description = "Tags para os recursos do API Gateway"
  type        = map(string)
  default     = {}
}
