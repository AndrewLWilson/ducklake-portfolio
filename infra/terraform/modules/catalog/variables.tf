variable "name_prefix" {
  description = "Prefix used in resource names (e.g. \"ducklake-portfolio-dev\")."
  type        = string
}

variable "vpc_id" {
  description = "VPC the Aurora cluster is deployed into."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the DB subnet group. Must span at least two AZs."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "Aurora requires a DB subnet group covering at least two AZs."
  }
}

variable "allowed_ingress_cidr_blocks" {
  description = "CIDR blocks permitted to reach Postgres on 5432. Tightened in M2 once Fargate task SGs exist."
  type        = list(string)
  default     = []
}

variable "allowed_ingress_security_group_ids" {
  description = "Security group IDs permitted to reach Postgres on 5432 (Fargate task SGs, etc)."
  type        = list(string)
  default     = []
}

variable "database_name" {
  description = "Initial database name. DuckDB ATTACH points at this."
  type        = string
  default     = "ducklake"
}

variable "master_username" {
  description = "Aurora master username. The password is generated and stored in Secrets Manager via manage_master_user_password."
  type        = string
  default     = "ducklake_admin"
}

variable "engine_version" {
  description = "Aurora PostgreSQL engine version. Must support Serverless v2 scale-to-zero (>= 16.3)."
  type        = string
  default     = "16.4"
}

variable "min_acu" {
  description = "Minimum Aurora Capacity Units. 0 enables scale-to-zero (auto-pause)."
  type        = number
  default     = 0
}

variable "max_acu" {
  description = "Maximum Aurora Capacity Units. 0.5 in dev, 1 in prod per plan §4.3."
  type        = number
  default     = 1
}

variable "seconds_until_auto_pause" {
  description = "Idle seconds before the cluster auto-pauses (scale-to-zero). 300–86400."
  type        = number
  default     = 300
}

variable "backup_retention_days" {
  description = "Days to retain automated snapshots. AWS Free Tier caps this at 1; raise to 7 (the plan §4.3 target) once free-tier credits are exhausted."
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "Whether to enable deletion protection on the cluster. True in prod."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Whether to skip the final snapshot on cluster deletion. False in prod."
  type        = bool
  default     = true
}
