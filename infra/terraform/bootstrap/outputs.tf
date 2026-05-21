output "state_bucket_name" {
  description = "Name of the S3 bucket holding Terraform state for the project."
  value       = aws_s3_bucket.tfstate.id
}

output "state_bucket_arn" {
  description = "ARN of the S3 bucket holding Terraform state."
  value       = aws_s3_bucket.tfstate.arn
}

output "aws_region" {
  description = "Region the state bucket lives in. Use this in downstream backend configs."
  value       = var.aws_region
}

output "backend_config_snippet" {
  description = "Copy/paste-ready backend block for downstream Terraform configurations."
  value       = <<-EOT
    terraform {
      backend "s3" {
        bucket       = "${aws_s3_bucket.tfstate.id}"
        key          = "envs/<ENV_NAME>/terraform.tfstate"
        region       = "${var.aws_region}"
        encrypt      = true
        use_lockfile = true
      }
    }
  EOT
}
