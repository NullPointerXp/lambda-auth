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

variable "tags" {
  description = "Tags para os recursos do API Gateway"
  type        = map(string)
  default     = {}
}
