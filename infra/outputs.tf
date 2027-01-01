output "site_url" {
  value = local.site_url
}

output "ecr_repository_url" {
  value = aws_ecr_repository.api.repository_url
}

output "web_bucket" {
  value = aws_s3_bucket.web.bucket
}

output "distribution_id" {
  value = aws_cloudfront_distribution.main.id
}

output "ecs_cluster" {
  value = aws_ecs_cluster.main.name
}

output "ecs_service" {
  value = aws_ecs_service.api.name
}

output "task_subnets" {
  value = aws_subnet.public[*].id
}

output "task_security_group" {
  value = aws_security_group.task.id
}

output "database_secret_name" {
  value = aws_secretsmanager_secret.database_url.name
}

output "openrouter_parameter_name" {
  value = aws_ssm_parameter.openrouter_api_key.name
}

# For the frontend production build (frontend/.env.production.local)
output "frontend_env" {
  value = <<-EOT
    VITE_COGNITO_REGION=${var.region}
    VITE_COGNITO_USER_POOL_ID=${aws_cognito_user_pool.main.id}
    VITE_COGNITO_APP_CLIENT_ID=${aws_cognito_user_pool_client.web.id}
    VITE_COGNITO_DOMAIN=${local.cognito_domain}
  EOT
}
