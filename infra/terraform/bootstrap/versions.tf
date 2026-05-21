terraform {
  required_version = ">= 1.13.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.70"
    }
  }

  # NOTE: the bootstrap module deliberately uses the local backend.
  # It cannot store its state in the S3 bucket it is responsible for creating
  # (classic chicken-and-egg). Commit the resulting terraform.tfstate to a
  # private location *outside* this repo, or accept that re-creating the bucket
  # is a one-time idempotent operation.
}
