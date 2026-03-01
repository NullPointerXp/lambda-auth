variable "function_name" {
  description = "Nome da função Lambda"
  type        = string
}

variable "runtime" {
  description = "Runtime da Lambda"
  type        = string
  default     = "java17"
}

variable "handler" {
  description = "Handler da Lambda (classe::método)"
  type        = string
}

variable "role_arn" {
  description = "ARN da IAM Role para a Lambda"
  type        = string
}

variable "timeout" {
  description = "Timeout em segundos"
  type        = number
  default     = 20
}

variable "memory_size" {
  description = "Memória alocada em MB"
  type        = number
  default     = 512
}

variable "s3_bucket" {
  description = "Bucket S3 com o artefato da Lambda"
  type        = string
}

variable "s3_key" {
  description = "Key do artefato no S3"
  type        = string
}

variable "source_code_hash" {
  description = "Hash do código para forçar atualização (null = gerenciado pelo CI/CD)"
  type        = string
  default     = null
}

variable "vpc_config" {
  description = "Configuração de VPC (null para desabilitar)"
  type = object({
    security_group_ids = list(string)
    subnet_ids         = list(string)
  })
  default = null
}

variable "environment_variables" {
  description = "Variáveis de ambiente da Lambda"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags para a função Lambda"
  type        = map(string)
  default     = {}
}
