# AWS Provider
variable "aws_region" {
  description = "Região AWS"
  type        = string
  default     = "us-east-1"
}

variable "aws_profile" {
  description = "Perfil AWS CLI"
  type        = string
  default     = "conta-pessoal"
}

# Projeto
variable "project_name" {
  description = "Nome base do projeto (usado como prefixo nos recursos)"
  type        = string
  default     = "lambda-auth"
}

# JWT
variable "jwt_secret" {
  description = "Segredo JWT HMAC256"
  type        = string
  sensitive   = true
}

# Banco de Dados (credenciais que não estão no remote state)
variable "db_user" {
  description = "Usuário do banco de dados"
  type        = string
  default     = "siaes_admin"
}

variable "db_password" {
  description = "Senha do banco de dados"
  type        = string
  sensitive   = true
}

# Tags
variable "common_tags" {
  description = "Tags comuns para todos os recursos"
  type        = map(string)
  default = {
    Project   = "SIAES"
    ManagedBy = "Terraform"
  }
}
