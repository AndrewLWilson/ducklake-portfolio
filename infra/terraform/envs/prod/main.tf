provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = var.project_name
      Environment = var.environment
      ManagedBy   = "terraform"
    }
  }
}

data "aws_caller_identity" "current" {}

locals {
  name_prefix = "${var.project_name}-${var.environment}"
}

module "networking" {
  source = "../../modules/networking"

  name_prefix          = local.name_prefix
  vpc_cidr             = "10.1.0.0/16"
  public_subnet_cidrs  = ["10.1.0.0/24", "10.1.1.0/24"]
  private_subnet_cidrs = ["10.1.10.0/24", "10.1.11.0/24"]
}

module "storage" {
  source = "../../modules/storage"

  name_prefix        = local.name_prefix
  bucket_name_suffix = data.aws_caller_identity.current.account_id
}

module "ecr" {
  source = "../../modules/ecr"

  name_prefix = local.name_prefix
}

module "catalog" {
  source = "../../modules/catalog"

  name_prefix = local.name_prefix
  vpc_id      = module.networking.vpc_id
  subnet_ids  = module.networking.private_subnet_ids

  # Prod will be tightened to Fargate task SGs only in M2. For now nothing
  # can reach the cluster from outside the VPC, and no Fargate workloads
  # exist yet, so the SG ingress list stays empty.
  allowed_ingress_cidr_blocks = []

  min_acu = 0
  max_acu = 1

  deletion_protection = true
  skip_final_snapshot = false
}
