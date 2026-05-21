# Partial backend config — bucket is supplied at init time via:
#   terraform init -backend-config="bucket=ducklake-portfolio-tfstate-<account_id>"
# `make tf.init ENV=prod` handles this automatically.
terraform {
  backend "s3" {
    key          = "envs/prod/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
