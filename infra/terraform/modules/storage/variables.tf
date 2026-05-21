variable "name_prefix" {
  description = "Prefix used in bucket names and Name tags (e.g. \"ducklake-portfolio-dev\")."
  type        = string
}

variable "bucket_name_suffix" {
  description = "Suffix appended to bucket names to keep them globally unique. Typically the AWS account ID."
  type        = string
}

variable "raw_data_glacier_transition_days" {
  description = "Days before raw-data Parquet objects transition to Glacier Instant Retrieval."
  type        = number
  default     = 90
}
