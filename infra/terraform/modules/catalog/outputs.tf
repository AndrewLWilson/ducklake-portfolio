output "instance_identifier" {
  description = "RDS instance identifier."
  value       = aws_db_instance.this.identifier
}

output "endpoint" {
  description = "Connection endpoint (host:port). DuckDB ATTACH points here."
  value       = aws_db_instance.this.endpoint
}

output "address" {
  description = "Hostname only (without port)."
  value       = aws_db_instance.this.address
}

output "port" {
  description = "Postgres port (5432)."
  value       = aws_db_instance.this.port
}

output "database_name" {
  description = "Initial database name."
  value       = aws_db_instance.this.db_name
}

output "master_username" {
  description = "Master username."
  value       = aws_db_instance.this.username
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the auto-managed master password."
  value       = one(aws_db_instance.this.master_user_secret[*].secret_arn)
}

output "security_group_id" {
  description = "Security group attached to the instance. Reference this from Fargate task SGs to allow 5432."
  value       = aws_security_group.this.id
}
