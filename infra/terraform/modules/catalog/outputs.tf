output "cluster_identifier" {
  description = "Aurora cluster identifier."
  value       = aws_rds_cluster.this.id
}

output "cluster_endpoint" {
  description = "Writer endpoint for the Aurora cluster. DuckDB ATTACH points here."
  value       = aws_rds_cluster.this.endpoint
}

output "cluster_reader_endpoint" {
  description = "Reader endpoint (same as writer on a single-instance cluster)."
  value       = aws_rds_cluster.this.reader_endpoint
}

output "cluster_port" {
  description = "Postgres port (5432)."
  value       = aws_rds_cluster.this.port
}

output "database_name" {
  description = "Initial database name on the cluster."
  value       = aws_rds_cluster.this.database_name
}

output "master_username" {
  description = "Master username for the cluster."
  value       = aws_rds_cluster.this.master_username
}

output "master_user_secret_arn" {
  description = "ARN of the Secrets Manager secret holding the auto-managed master password."
  value       = one(aws_rds_cluster.this.master_user_secret[*].secret_arn)
}

output "security_group_id" {
  description = "Security group attached to the cluster. Reference this from Fargate task SGs to allow 5432."
  value       = aws_security_group.this.id
}
