output "raw_data_bucket_name" {
  description = "Name of the raw-data S3 bucket. dlt writes Parquet here."
  value       = aws_s3_bucket.this["raw_data"].id
}

output "raw_data_bucket_arn" {
  description = "ARN of the raw-data bucket."
  value       = aws_s3_bucket.this["raw_data"].arn
}

output "dbt_artifacts_bucket_name" {
  description = "Name of the dbt-artifacts S3 bucket. Holds manifest.json / run_results.json for Lightdash and docs."
  value       = aws_s3_bucket.this["dbt_artifacts"].id
}

output "dbt_artifacts_bucket_arn" {
  description = "ARN of the dbt-artifacts bucket."
  value       = aws_s3_bucket.this["dbt_artifacts"].arn
}
