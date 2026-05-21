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
  vpc_cidr             = "10.0.0.0/16"
  public_subnet_cidrs  = ["10.0.0.0/24", "10.0.1.0/24"]
  private_subnet_cidrs = ["10.0.10.0/24", "10.0.11.0/24"]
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

  # Dev: allow anything in the VPC to reach Postgres so the manual
  # verification step (plan §10 M1) is easy. Tightened in M2 once Fargate
  # task SGs exist.
  allowed_ingress_cidr_blocks = [module.networking.vpc_cidr_block]

  # Plan §4.3 originally specified max 0.5 ACU for dev, but AWS now enforces
  # max_capacity >= 1.0 on Aurora Serverless v2. Both envs scale to zero when
  # idle so the practical cost difference is negligible.
  min_acu = 0
  max_acu = 1

  deletion_protection = false
  skip_final_snapshot = true
}
