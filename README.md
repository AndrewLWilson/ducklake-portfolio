# DuckLake Portfolio — Composable Open-Source Lakehouse on AWS

A portfolio-grade lakehouse built on entirely open-source components, deployed via Terraform to AWS. Every layer — extraction, storage, transformation, BI, and CI/CD — is defined as code and deployable from a single PR.

**Stack:** Terraform · [dlt](https://dlthub.com/) · [DuckLake](https://ducklake.select/) · [dbt](https://www.getdbt.com/) (dbt-duckdb) · [Lightdash](https://www.lightdash.com/) · AWS Fargate · Aurora Serverless v2 · S3

## Status

✅ **M1 — Infra.** Networking, storage, ECR, and RDS PostgreSQL catalog modules deployed to **dev** and **prod**. Catalog pivoted from Aurora Serverless v2 to plain RDS `db.t3.micro` to stay on AWS Free Tier (Aurora requires `WithExpressConfiguration` which Terraform's AWS provider does not expose). Next: **M2** — dlt source for USGS earthquakes on Fargate. See [docs/Andrew_Wilson_DuckLake_Project_Plan.md](docs/Andrew_Wilson_DuckLake_Project_Plan.md) for the full plan and milestone breakdown.

## Architecture

See [docs/Andrew_Wilson_DuckLake_Architecture.svg](docs/Andrew_Wilson_DuckLake_Architecture.svg) for the full layered diagram. Six layers, each independently deployable but tied together by Terraform and GitHub Actions:

1. **Extract & Load** — dlt on Fargate writes raw Parquet to S3.
2. **Storage** — S3 holds Hive-partitioned Parquet and the DuckLake data layer.
3. **Catalog** — Aurora Serverless v2 Postgres holds the DuckLake catalog with scale-to-zero.
4. **Transform** — dbt-duckdb + the ducklake extension, run on GitHub Actions for CI and Fargate for prod.
5. **BI** — Lightdash on ECS (single task, three containers) reads dbt's `manifest.json` and queries DuckDB-with-DuckLake-attached. Dimensions, metrics, and dashboards are YAML in this repo.
6. **CI/CD** — GitHub Actions orchestrates Terraform plans, dlt builds, dbt CI, and Lightdash preview environments per PR.

## Repository layout

```
.github/workflows/   # CI/CD pipelines
infra/terraform/     # Modules (networking, storage, catalog, ecr, fargate-job, lightdash, observability) and envs (dev, prod)
pipelines/dlt/       # dlt sources (NOAA, USGS) and pipeline entrypoint
transforms/dbt/      # dbt project: staging, intermediate, marts, exposures; Lightdash YAML lives alongside schema.yml
bi/lightdash/        # Lightdash project config and dashboard YAML
docs/                # Architecture, runbook, cost model, ADRs
```

## Getting started

This project is not yet deployable end-to-end. To follow along:

1. **Create an AWS account.** See [docs/aws-bootstrap.md](docs/aws-bootstrap.md) for the manual signup checklist and what to configure first.
2. **Bootstrap the Terraform state backend.** See [infra/terraform/bootstrap/README.md](infra/terraform/bootstrap/README.md).
3. **Deploy the M1 infra to dev:**
   ```bash
   make tf.init  ENV=dev    # resolves the state bucket from `aws sts`
   make tf.plan  ENV=dev
   make tf.apply ENV=dev
   ```
   Repeat with `ENV=prod` once dev looks healthy.
4. Follow the milestone plan in [docs/Andrew_Wilson_DuckLake_Project_Plan.md](docs/Andrew_Wilson_DuckLake_Project_Plan.md) (§10).

## Architecture decisions

All ADRs live in [docs/adr/](docs/adr/). See [docs/adr/README.md](docs/adr/README.md) for the index.

## Cost target

$40–100/mo idle. See plan §9 for the breakdown.

## License

TBD — will be MIT or Apache 2.0 before the repo goes public.
