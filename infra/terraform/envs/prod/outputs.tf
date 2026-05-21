output "vpc_id" {
  value       = module.networking.vpc_id
  description = "VPC ID."
}

output "private_subnet_ids" {
  value       = module.networking.private_subnet_ids
  description = "Private subnet IDs (Aurora, Fargate)."
}

output "public_subnet_ids" {
  value       = module.networking.public_subnet_ids
  description = "Public subnet IDs (ALB)."
}

output "raw_data_bucket" {
  value       = module.storage.raw_data_bucket_name
  description = "Bucket dlt writes Parquet into."
}

output "dbt_artifacts_bucket" {
  value       = module.storage.dbt_artifacts_bucket_name
  description = "Bucket for dbt manifest.json / run_results.json."
}

output "ecr_repository_urls" {
  value       = module.ecr.repository_urls
  description = "Map of logical repo name to ECR repository URL."
}

output "catalog_endpoint" {
  value       = module.catalog.cluster_endpoint
  description = "Aurora writer endpoint for the DuckLake catalog."
}

output "catalog_database" {
  value       = module.catalog.database_name
  description = "Initial database name on the catalog cluster."
}

output "catalog_master_user_secret_arn" {
  value       = module.catalog.master_user_secret_arn
  description = "ARN of the Secrets Manager secret holding the master credentials."
}

output "catalog_security_group_id" {
  value       = module.catalog.security_group_id
  description = "Catalog SG; reference from Fargate task SGs in M2."
}
