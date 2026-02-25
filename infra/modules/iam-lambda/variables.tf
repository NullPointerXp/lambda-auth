variable "role_name" {
  description = "Nome da IAM Role"
  type        = string
}

variable "s3_bucket_arn" {
  description = "ARN do bucket S3 para permissão de leitura"
  type        = string
}

variable "enable_vpc_access" {
  description = "Habilitar acesso VPC (ENI). Se false, usa apenas BasicExecutionRole"
  type        = bool
  default     = true
}

variable "tags" {
  description = "Tags para os recursos"
  type        = map(string)
  default     = {}
}
