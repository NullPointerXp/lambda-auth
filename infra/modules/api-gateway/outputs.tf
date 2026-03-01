output "api_id" {
  description = "ID da API Gateway"
  value       = aws_apigatewayv2_api.this.id
}

output "api_url" {
  description = "URL de invocação da API"
  value       = aws_apigatewayv2_api.this.api_endpoint
}

output "execution_arn" {
  description = "ARN de execução da API Gateway"
  value       = aws_apigatewayv2_api.this.execution_arn
}
