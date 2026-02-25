resource "aws_lambda_function" "this" {
  function_name = var.function_name

  runtime = var.runtime
  handler = var.handler
  role    = var.role_arn

  timeout     = var.timeout
  memory_size = var.memory_size

  s3_bucket = var.s3_bucket
  s3_key    = var.s3_key

  source_code_hash = var.source_code_hash

  dynamic "vpc_config" {
    for_each = var.vpc_config != null ? [var.vpc_config] : []
    content {
      security_group_ids = vpc_config.value.security_group_ids
      subnet_ids         = vpc_config.value.subnet_ids
    }
  }

  dynamic "environment" {
    for_each = length(var.environment_variables) > 0 ? [var.environment_variables] : []
    content {
      variables = environment.value
    }
  }

  tags = var.tags
}
