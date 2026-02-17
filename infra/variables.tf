variable "artifact_bucket" {
  type        = string
  description = "Bucket S3 para armazenar o jar da Lambda"
  default     = "tfstate-fiap-788027593355"
}

variable "jwt_secret" {
  type        = string
  description = "Segredo JWT HMAC256"
  default     = "dev-secret"
}

variable "db_port" {
  type        = string
  default     = "5432"
}

variable "db_name" {
  type        = string
  default     = "siaes"
}

variable "db_user" {
  type        = string
  default     = "siaes_admin"
}

variable "db_password" {
  type        = string
  default     = "password"
}

variable "jar_path" {
  type        = string
  description = "Caminho do jar gerado pelo Maven"
  default     = "../target/lambda-auth-1.0-SNAPSHOT.jar"
}

variable "lambda_role_arn" {
  type        = string
  description = "Role IAM existente da AWS Academy (LabRole)"
  default     = "arn:aws:iam::788027593355:role/LabRole"
}
