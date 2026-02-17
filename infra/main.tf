data "aws_caller_identity" "current" {}

# Criado na infra-db
data "aws_ssm_parameter" "rds_sg_id" {
  name = "/siaes/vpc/rds_sg_id"
}

data "aws_ssm_parameter" "private_subnets" {
  name = "/siaes/vpc/private_subnets"
}

data "aws_ssm_parameter" "db_host" {
  name = "/siaes/db_host"
}

locals {
  subnet_ids = split(",", data.aws_ssm_parameter.private_subnets.value)
}

# Upload do JAR no S3
resource "aws_s3_object" "lambda_jar" {
  bucket = var.artifact_bucket
  key    = "lambda-auth/artifacts/lambda-auth.jar"
  source = var.jar_path

  # força update quando o jar mudar
  etag = filemd5(var.jar_path)
}

# Lambda 1: JWT Authorizer
resource "aws_lambda_function" "jwt_authorizer" {
  function_name = "lambda-auth-jwt-authorizer"

  #força update da lambda
  source_code_hash = filebase64sha256(var.jar_path)
  # AWS Academy: role pronta (LabRole)
  role    = var.lambda_role_arn
  runtime = "java17"
  handler = "br.com.challenge.authorizer.App::handleRequest"

  timeout     = 20
  memory_size = 512

  s3_bucket = aws_s3_object.lambda_jar.bucket
  s3_key    = aws_s3_object.lambda_jar.key

  environment {
    variables = {
      JWT_SECRET = var.jwt_secret
    }
  }

  depends_on = [
    aws_s3_object.lambda_jar
  ]
}

# Lambda 2: Authenticate (VPC + DB)
resource "aws_lambda_function" "auth" {
  function_name = "lambda-auth-authenticate"
#força update lambda
  source_code_hash = filebase64sha256(var.jar_path)
  # AWS Academy: role pronta (LabRole)
  role    = var.lambda_role_arn
  runtime = "java17"
  handler = "br.com.challenge.auth.AuthHandler::handleRequest"

  timeout     = 20
  memory_size = 512

  s3_bucket = aws_s3_object.lambda_jar.bucket
  s3_key    = aws_s3_object.lambda_jar.key

  # VPC config da infra-db via SSM
  vpc_config {
    security_group_ids = [data.aws_ssm_parameter.rds_sg_id.value]
    subnet_ids         = local.subnet_ids
  }

  environment {
    variables = {
      JWT_SECRET  = var.jwt_secret
      DB_HOST     = data.aws_ssm_parameter.db_host.value
      DB_PORT     = var.db_port
      DB_NAME     = var.db_name
      DB_USER     = var.db_user
      DB_PASSWORD = var.db_password
    }
  }

  depends_on = [
    aws_s3_object.lambda_jar
  ]
}

# API Gateway HTTP API
resource "aws_apigatewayv2_api" "auth_api" {
  name          = "fiap-auth-api"
  protocol_type = "HTTP"
}

resource "aws_apigatewayv2_stage" "prod" {
  api_id      = aws_apigatewayv2_api.auth_api.id
  name        = "Prod"
  auto_deploy = true
}

# Integração com Lambda (proxy)
resource "aws_apigatewayv2_integration" "auth_integration" {
  api_id = aws_apigatewayv2_api.auth_api.id

  integration_type = "AWS_PROXY"
  integration_uri  = aws_lambda_function.auth.invoke_arn

  integration_method = "POST"
  payload_format_version = "2.0"
}

# Rota POST /authenticate
resource "aws_apigatewayv2_route" "authenticate" {
  api_id = aws_apigatewayv2_api.auth_api.id

  route_key = "POST /authenticate"
  target    = "integrations/${aws_apigatewayv2_integration.auth_integration.id}"
}

# Permissão para o API Gateway invocar a Lambda
resource "aws_lambda_permission" "allow_apigw_invoke_auth" {
  statement_id  = "AllowAPIGatewayInvokeAuth"
  action        = "lambda:InvokeFunction"
  function_name = aws_lambda_function.auth.function_name
  principal     = "apigateway.amazonaws.com"

  source_arn = "${aws_apigatewayv2_api.auth_api.execution_arn}/*/*"
}

#aqui foi criado para gerar a tabela de validação podemos rever essa regra mais para frente
resource "aws_lambda_function" "db_init" {
  function_name = "lambda-db-init"
#força update lambda
  source_code_hash = filebase64sha256(var.jar_path)
  role    = var.lambda_role_arn
  runtime = "java17"
  handler = "br.com.challenge.dbinit.DbInitHandler::handleRequest"

  timeout     = 60
  memory_size = 512

  s3_bucket = aws_s3_object.lambda_jar.bucket
  s3_key    = aws_s3_object.lambda_jar.key

  vpc_config {
    security_group_ids = [data.aws_ssm_parameter.rds_sg_id.value]
    subnet_ids         = local.subnet_ids
  }

  environment {
    variables = {
      DB_HOST     = data.aws_ssm_parameter.db_host.value
      DB_PORT     = var.db_port
      DB_NAME     = var.db_name
      DB_USER     = var.db_user
      DB_PASSWORD = var.db_password
    }
  }

  depends_on = [
    aws_s3_object.lambda_jar
  ]
}

