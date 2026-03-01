resource "aws_s3_bucket" "this" {
  bucket = var.bucket_name

  tags = var.tags
}

data "archive_file" "placeholder" {
  type        = "zip"
  output_path = "${path.module}/placeholder.zip"

  source {
    content  = "placeholder"
    filename = "placeholder.txt"
  }
}

resource "aws_s3_object" "placeholder" {
  bucket       = aws_s3_bucket.this.id
  key          = var.artifact_key
  source       = data.archive_file.placeholder.output_path
  etag         = data.archive_file.placeholder.output_md5
  content_type = "application/zip"

  lifecycle {
    ignore_changes = [source, etag, content_type]
  }
}
