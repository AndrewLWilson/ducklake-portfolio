variable "aws_region" {
  description = "AWS region for the state bucket. Should match the region used by the rest of the project."
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Short identifier used in resource names and tags."
  type        = string
  default     = "ducklake-portfolio"
}

variable "state_bucket_suffix" {
  description = "Optional suffix appended to the bucket name to keep it globally unique. If empty, the AWS account ID is used."
  type        = string
  default     = ""
}

variable "tags" {
  description = "Tags applied to all resources created by this module."
  type        = map(string)
  default = {
    Project   = "ducklake-portfolio"
    ManagedBy = "terraform"
    Layer     = "bootstrap"
  }
}
