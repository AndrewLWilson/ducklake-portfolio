# Partial backend config — bucket is supplied at init time via:
#   terraform init -backend-config="bucket=ducklake-portfolio-tfstate-<account_id>"
# The Makefile target `make tf.init ENV=dev` resolves the account id from
# `aws sts get-caller-identity` and passes it automatically.
terraform {
  backend "s3" {
    key          = "envs/dev/terraform.tfstate"
    region       = "us-west-2"
    encrypt      = true
    use_lockfile = true
  }
}
