output "jwt_authorizer_lambda_name" {
  value = aws_lambda_function.jwt_authorizer.function_name
}

output "jwt_authorizer_lambda_arn" {
  value = aws_lambda_function.jwt_authorizer.arn
}

output "auth_lambda_name" {
  value = aws_lambda_function.auth.function_name
}

output "auth_lambda_arn" {
  value = aws_lambda_function.auth.arn
}

#api gateway saida
output "api_url" {
  value = aws_apigatewayv2_stage.prod.invoke_url
}

#lambda criação banco
output "db_init_lambda_name" {
  value = aws_lambda_function.db_init.function_name
}