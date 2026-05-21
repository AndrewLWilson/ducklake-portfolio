# Changelog

All notable changes to this project will be documented here. Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- **M1 deployed to dev and prod.** 41 resources in dev (`10.0.0.0/16`, catalog SG open to VPC CIDR), 40 in prod (`10.1.0.0/16`, deletion protection on, catalog SG closed). Manual verification per plan §10 passed: S3 PUT/LIST/DELETE, ECR `describe-repositories`, RDS `available`.
- M1 infra modules under `infra/terraform/modules/`:
  - `networking` — VPC, 2 public + 2 private subnets across AZs, IGW, route tables, S3 gateway endpoint, interface endpoints for ECR API/DKR, CloudWatch Logs, and Secrets Manager. No NAT Gateway (cost — endpoints cover Fargate's egress needs).
  - `storage` — `raw-data` and `dbt-artifacts` S3 buckets with versioning, AES256 SSE, full public-access block, TLS-only / account-only bucket policies, and a Glacier-IR lifecycle on raw-data after 90 days.
  - `ecr` — three private repos (`dlt-runner`, `dbt-runner`, `lightdash-mirror`) with scan-on-push, AES256 encryption, and lifecycle rules.
  - `catalog` — RDS PostgreSQL 16 on `db.t3.micro` (free-tier eligible), encrypted storage, master password managed via Secrets Manager, private-subnet placement. **Deviation from plan §1.2:** Aurora Serverless v2 was the original choice for scale-to-zero, but AWS Free Tier requires `WithExpressConfiguration` on the API which the Terraform provider does not expose. db.t3.micro is free for the 12-month free-tier window. ADR 0003 (deferred to M3) will document this pivot.
- `infra/terraform/envs/dev` and `infra/terraform/envs/prod` compositions wiring the four modules with env-specific values (dev: 0/0.5 ACU, 10.0.0.0/16; prod: 0/1 ACU, deletion protection, 10.1.0.0/16).
- Partial S3 backend config per env. `make tf.init ENV=<env>` resolves the bucket name from `aws sts get-caller-identity` so the backend block doesn't need to be edited per account.
- Makefile targets `tf.plan`, `tf.apply`, `tf.output`, `tf.fmt`, `tf.validate`.
- M0 foundations: repo skeleton, top-level directory structure for `infra/`, `pipelines/`, `transforms/`, `bi/`, `docs/`, and `.github/workflows/`.
- ADRs 0001 (DuckLake vs Iceberg), 0006 (monorepo structure), 0008 (self-hosted vs MotherDuck).
- Terraform state-backend bootstrap module under `infra/terraform/bootstrap/` (S3 with native locking).
- AWS bootstrap checklist at `docs/aws-bootstrap.md`.
- `Makefile` with placeholders for the per-layer commands that future milestones will fill in.

[Unreleased]: https://github.com/AndrewLWilson/ducklake-portfolio/compare/HEAD...HEAD
