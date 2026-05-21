variable "aws_region" {
  description = "AWS region. Should match the bootstrap state bucket's region."
  type        = string
  default     = "us-west-2"
}

variable "project_name" {
  description = "Short identifier baked into resource names and tags."
  type        = string
  default     = "ducklake-portfolio"
}

variable "environment" {
  description = "Environment name. Drives the name_prefix passed to modules."
  type        = string
  default     = "prod"
}
