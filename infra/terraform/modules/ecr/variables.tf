variable "name_prefix" {
  description = "Prefix used in repo names (e.g. \"ducklake-portfolio-dev\")."
  type        = string
}

variable "repositories" {
  description = "Logical repo names to create. Each becomes \"<name_prefix>-<name>\"."
  type        = set(string)
  default = [
    "dlt-runner",
    "dbt-runner",
    "lightdash-mirror",
  ]
}

variable "max_image_count" {
  description = "Number of tagged images to retain per repo before lifecycle expiry."
  type        = number
  default     = 20
}
