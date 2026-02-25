resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name

  tags = var.tags
}

# criado para funcionar ao provisionar pela primeira vez a infra
resource "aws_s3_object" "placeholder" {
  bucket       = aws_s3_bucket.this.id
  key          = var.artifact_key
  content      = "placeholder"
  content_type = "application/zip"

  lifecycle {
    ignore_changes = [content, etag, content_type]
  }
}
