# Terraform state-backend bootstrap

This module creates the S3 bucket that every other Terraform configuration in this repo uses for remote state. It is **run once per AWS account**, before any environment-level Terraform.

## What this creates

- An S3 bucket named `ducklake-portfolio-tfstate-<account-id>` (override via `state_bucket_suffix`).
- Bucket versioning, AES-256 SSE, full public-access block.
- Bucket policy that denies non-TLS and cross-account access.
- Lifecycle rule that expires non-current versions after 90 days and aborts incomplete multipart uploads after 7.

## Why no DynamoDB lock table

Terraform 1.11+ supports S3-native state locking via `use_lockfile = true` in the backend config. The lock is a small object in the same bucket; no separate DynamoDB table is required. The original plan (§10 M0) called for "S3 + DynamoDB" — this module deviates because the modern equivalent is cleaner and one less resource to maintain. If you specifically want DynamoDB locks instead, swap the backend-config snippet (output `backend_config_snippet`) for the DynamoDB form, and add an `aws_dynamodb_table` resource here.

## Chicken-and-egg note

This module uses the **local backend** — it cannot store its own state in the bucket it creates. After apply, the resulting `terraform.tfstate` lives next to `main.tf` on disk. Two reasonable handling options:

- **Treat it as ephemeral.** The module is idempotent: re-running `terraform apply` against an existing bucket is a no-op. Losing the state file is recoverable by re-applying.
- **Stash the state file outside this repo** in a separate private location (1Password, a personal-archive S3 bucket in a different account, etc.). This is the safer option once `prevent_destroy` is added (a candidate for M1 hardening).

Either way: **do not commit `terraform.tfstate` to git.** The repo `.gitignore` excludes it.

## Usage

```bash
# from the repo root
make bootstrap.init
make bootstrap.plan     # review carefully
make bootstrap.apply
```

Or directly:

```bash
cd infra/terraform/bootstrap
terraform init
terraform plan -var="aws_region=us-west-2"
terraform apply -var="aws_region=us-west-2"
```

After apply, copy the `backend_config_snippet` output into each env's `backend.tf` (or pass via `-backend-config`), replacing `<ENV_NAME>` with `dev` or `prod`.

## Prerequisites

- AWS credentials configured for the target account (see `docs/aws-bootstrap.md`).
- Terraform >= 1.13 (pinned in `.terraform-version`).
