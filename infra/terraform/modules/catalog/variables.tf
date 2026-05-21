variable "name_prefix" {
  description = "Prefix used in resource names (e.g. \"ducklake-portfolio-dev\")."
  type        = string
}

variable "vpc_id" {
  description = "VPC the database is deployed into."
  type        = string
}

variable "subnet_ids" {
  description = "Private subnet IDs for the DB subnet group. Must span at least two AZs."
  type        = list(string)
  validation {
    condition     = length(var.subnet_ids) >= 2
    error_message = "RDS requires a DB subnet group covering at least two AZs."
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
  description = "Master username. Password is generated and stored in Secrets Manager via manage_master_user_password."
  type        = string
  default     = "ducklake_admin"
}

variable "engine_version" {
  description = "PostgreSQL engine version. Use a version actually published for RDS (see `aws rds describe-db-engine-versions --engine postgres`)."
  type        = string
  default     = "16.14"
}

variable "instance_class" {
  description = "RDS instance class. db.t3.micro is the free-tier eligible default."
  type        = string
  default     = "db.t3.micro"
}

variable "allocated_storage" {
  description = "Allocated storage in GB. Free tier covers 20GB."
  type        = number
  default     = 20
}

variable "storage_type" {
  description = "Storage type. gp2 is free-tier eligible; gp3 is cheaper at scale but bills outside free tier."
  type        = string
  default     = "gp2"
}

variable "backup_retention_days" {
  description = "Days to retain automated snapshots. AWS Free Tier caps this at 1; raise once free-tier credits are exhausted."
  type        = number
  default     = 1
}

variable "deletion_protection" {
  description = "Whether to enable deletion protection. True in prod."
  type        = bool
  default     = false
}

variable "skip_final_snapshot" {
  description = "Whether to skip the final snapshot on deletion. False in prod."
  type        = bool
  default     = true
}
