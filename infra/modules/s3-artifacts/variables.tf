variable "bucket_name" {
  description = "Nome do bucket S3"
  type        = string
}

variable "artifact_key" {
  description = "Key do artefato no bucket (placeholder criado para bootstrap)"
  type        = string
}

variable "tags" {
  description = "Tags para os recursos"
  type        = map(string)
  default     = {}
}
