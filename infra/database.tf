# The database is on Supabase (made by hand). AWS only holds the secrets.
# Terraform creates them empty. You type the values in, so they are not in git or in the state.

resource "aws_secretsmanager_secret" "database_url" {
  name                    = "${var.name}/database-url"
  description             = "Supabase session pooler URL (postgresql+asyncpg://...?ssl=require)"
  recovery_window_in_days = 7
}

# Parameter Store is free for this kind of value. value_wo is write-only: Terraform never
# reads the real key back.
resource "aws_ssm_parameter" "openrouter_api_key" {
  name             = "/${var.name}/openrouter-api-key"
  type             = "SecureString"
  value_wo         = "replace-me"
  value_wo_version = 1
}
