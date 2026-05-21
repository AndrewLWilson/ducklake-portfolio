variable "name_prefix" {
  description = "Prefix used in resource names and Name tags (e.g. \"ducklake-portfolio-dev\")."
  type        = string
}

variable "vpc_cidr" {
  description = "Primary CIDR block for the VPC."
  type        = string
}

variable "public_subnet_cidrs" {
  description = "Two CIDRs for public subnets, one per AZ. ALB requires two AZs even when only one is hot."
  type        = list(string)
  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Provide exactly two public subnet CIDRs."
  }
}

variable "private_subnet_cidrs" {
  description = "Two CIDRs for private subnets, one per AZ. Holds Aurora and Fargate tasks."
  type        = list(string)
  validation {
    condition     = length(var.private_subnet_cidrs) == 2
    error_message = "Provide exactly two private subnet CIDRs."
  }
}
