# Project Plan v2

## A Composable, Open-Source Lakehouse on AWS

*Terraform · dlt · DuckLake · dbt · Lightdash*

---

**AUTHOR:** Andrew Wilson
**DATE:** April 26, 2026
**STATUS:** Plan, v2 — supersedes v1
**CHANGE:** Replaced Metabase with Lightdash; restored full self-hosted thesis after MotherDuck detour

---

## 0. What Changed Since v1

Two design decisions have been resolved since the v1 plan, both for the better:

### Decision 1: BI tool — Lightdash

v1 specified Metabase OSS plus a custom YAML-as-code tool to work around the fact that Metabase's serialization feature is gated to Pro/Enterprise. That was a workable but unsatisfying answer. Lightdash solves the problem cleanly: dashboards, charts, metrics, and dimensions are all defined in YAML alongside the dbt project and pushed via CLI. The PR-to-prod story is native, not built around a missing feature.

Lightdash also replaces dbt-metabase as the semantic layer integration. Lightdash reads the dbt manifest directly and turns dbt models into Explores, so the semantic layer is the dbt project. This is exactly the warehouse-native, single-source-of-truth model the project's thesis advocates for.

### Decision 2: MotherDuck — not used

A brief detour considered MotherDuck for both the lakehouse and BI (via Dives). Three findings closed that path:

1. MotherDuck's free tier was materially tightened in early 2026 with no $25 tier and a 3-user cap.
2. The Free Account terms restrict use to internal business purposes which conflicts with public-portfolio sharing.
3. MotherDuck's hosted DuckLake is on v0.4 while the open-source DuckLake spec hit v1.0 on April 13, 2026.

The self-hosted-on-AWS path is both more architecturally honest and now also the more current implementation of DuckLake.

Net effect on the plan: the original "warehouse-native, fully self-hosted, open-source on AWS" thesis is preserved; the BI-as-code story is significantly stronger; the Metabase ADR is replaced with a Lightdash-vs-Evidence ADR.

---

## 1. Project Thesis

Build a portfolio-grade lakehouse demonstrating warehouse-native, composable architecture on entirely open-source components, deployed via Terraform to AWS. Every layer — extraction, storage, transformation, BI, and CI/CD — is defined as code and deployable from a single PR. The story this project tells: *"I have strong opinions about how modern data infrastructure should be built, and here is a working system that proves I can build it."*

### 1.1 What this project demonstrates

- Full-stack ownership of a modern data platform across infra, ingestion, transformation, BI, and CI/CD.
- Architectural taste — preference for warehouse-native, open-source, composable systems over managed black boxes.
- Production sensibilities — environment isolation, cost awareness, governance, observability, and PR-driven deploys.
- Engagement with bleeding edge — DuckLake v1.0 shipped April 13, 2026; building on a freshly-stable spec is a stronger story than building on yesterday's defaults.
- True end-to-end IaC — with Lightdash, even dashboards, metrics, and dimensions are git-versioned alongside dbt models. There is no "clicked something in a UI" layer in this project.

### 1.2 Locked-in decisions

- **Source:** NOAA / USGS public APIs (geophysics tie-in, true differentiator vs. typical GitHub-API portfolios).
- **Repo:** monorepo with clear top-level directories.
- **AWS:** new dedicated account; isolation by account boundary.
- **dlt compute:** Fargate scheduled task.
- **dbt compute:** GitHub Actions for CI checks against dev; Fargate for prod scheduled runs.
- **DuckLake catalog:** Aurora Serverless v2 Postgres with scale-to-zero (self-hosted DuckLake).
- **BI:** Lightdash, self-hosted on ECS Fargate with its own small Postgres for app state.
- **Time budget:** open-ended, ship when ready.
- **Monthly cost target:** $40–100/mo; estimate lands at $65–85/mo idle.

---

## 2. Target Architecture

Six logical layers, each independently deployable but tied together by Terraform, GitHub Actions, and shared S3/RDS resources.

### 2.1 Layer diagram

```
                    ┌──────────────────────────────────────────────┐
                    │     GitHub Actions (CI/CD orchestration)     │
                    └────────────┬─────────────────────────────────┘
                                 │
        ┌────────────────────────┼─────────────────────────────────┐
        ▼                        ▼                                 ▼
  ┌───────────┐          ┌──────────────┐                  ┌──────────────┐
  │ Terraform │ ───────▶ │   AWS infra  │                  │  Lightdash   │
  │  (infra)  │          │  (Fargate,   │                  │  OSS (ECS):  │
  └───────────┘          │   Aurora,    │                  │  app +       │
                         │   S3, ECR,   │                  │  app-postgres│
                         │   IAM, VPC)  │                  │  + headless  │
                         └──────┬───────┘                  │  browser     │
                                │                          └──────┬───────┘
            ┌───────────────────┼───────────────────┐             │
            ▼                   ▼                   ▼             │ reads dbt manifest
     ┌─────────────┐     ┌─────────────┐     ┌──────────────────────┐
     │ dlt (EL)    │     │   S3 raw/   │     │   DuckLake catalog   │
     │ Fargate     │ ──▶ │  parquet    │ ◀── │   (Aurora Postgres)  │
     │ scheduled   │     │  partitions │     │                      │
     └─────────────┘     └─────────────┘     └──────────┬───────────┘
                                                        │
                                                        ▼
                                                ┌───────────────┐
                                                │ dbt-duckdb +  │ ◀──── Lightdash queries
                                                │ ducklake ext. │       via DuckDB target
                                                │ (GHA + Fargate)│
                                                └───────────────┘
```

### 2.2 Data flow

- dlt extracts from NOAA/USGS APIs on a Fargate scheduled task and writes raw Parquet to `s3://<bucket>/raw/<source>/<table>/year=YYYY/month=MM/day=DD/`.
- dbt-duckdb runs with the ducklake extension, connecting to the Aurora Postgres catalog and to S3 via httpfs. Sources are S3 Parquet via DuckDB's `read_parquet`; staging, intermediate, and marts all materialize as DuckLake tables.
- Lightdash reads the compiled dbt `manifest.json` to generate Explores, then queries DuckDB (with DuckLake attached) to render charts. Lightdash's own Postgres holds dashboard YAML state, user accounts, and saved chart configurations.
- Everything is private VPC except a public ALB serving Lightdash.

---

## 3. Repository Layout

> **Changes from v1:** `bi/metabase/` replaced with `bi/lightdash/`. The custom YAML-as-code tool is gone — Lightdash uses native YAML inside the dbt project. The Metabase ADR is replaced by a Lightdash-vs-Evidence ADR.

```
ducklake-portfolio/
├── .github/
│   └── workflows/
│       ├── terraform-plan.yml      # PR: terraform plan on changed envs
│       ├── terraform-apply.yml     # main: apply to prod
│       ├── dlt-build-push.yml      # build dlt image, push to ECR
│       ├── dbt-ci.yml              # PR: dbt build against dev, run tests
│       ├── dbt-prod.yml            # cron: dbt run against prod (Fargate)
│       └── lightdash-deploy.yml    # PR: lightdash preview env; merge: lightdash deploy to prod
├── infra/
│   └── terraform/
│       ├── envs/
│       │   ├── dev/
│       │   └── prod/
│       └── modules/
│           ├── networking/         # VPC, subnets, endpoints
│           ├── storage/            # S3 buckets (raw, dbt artifacts, tf state)
│           ├── catalog/            # Aurora Serverless v2 Postgres for DuckLake
│           ├── ecr/                # repos for dlt + dbt + lightdash images
│           ├── fargate-job/        # generic scheduled-task module
│           ├── lightdash/          # ECS service (3 containers) + ALB + RDS app DB
│           └── observability/      # CloudWatch dashboards, alarms
├── pipelines/
│   └── dlt/
│       ├── pyproject.toml
│       ├── Dockerfile
│       ├── sources/
│       │   ├── noaa.py             # @dlt.source for NOAA
│       │   └── usgs.py             # @dlt.source for USGS
│       ├── pipelines/
│       │   └── run_pipeline.py
│       └── tests/
├── transforms/
│   └── dbt/
│       ├── dbt_project.yml
│       ├── profiles/
│       │   ├── ci.yml              # for GHA
│       │   └── prod.yml            # for Fargate
│       ├── models/
│       │   ├── staging/            # 1:1 raw S3 Parquet → DuckLake stg_*
│       │   ├── intermediate/
│       │   ├── marts/
│       │   │   ├── seismicity/     # USGS facts/dims + Lightdash YAML
│       │   │   └── climate/        # NOAA facts/dims + Lightdash YAML
│       │   └── exposure/           # views consumed by Lightdash dashboards
│       ├── macros/                 # ducklake/duckdb attach helpers
│       ├── tests/
│       └── seeds/
├── bi/
│   └── lightdash/
│       ├── lightdash.yml           # project-level Lightdash config
│       ├── dashboards/             # Lightdash dashboard YAML
│       │   ├── seismicity_overview.yml
│       │   └── climate_overview.yml
│       ├── charts/                 # saved chart YAML (optional)
│       └── README.md               # how to lightdash deploy / preview
├── docs/
│   ├── adr/
│   │   ├── 0001-ducklake-vs-iceberg.md
│   │   ├── 0002-fargate-over-lambda-for-dlt.md
│   │   ├── 0003-aurora-serverless-v2-for-catalog.md
│   │   ├── 0004-lightdash-vs-evidence.md          # NEW (replaces metabase ADR)
│   │   ├── 0005-dbt-execution-split-gha-and-fargate.md
│   │   ├── 0006-monorepo-structure.md
│   │   ├── 0007-dlt-as-raw-only-writer.md
│   │   └── 0008-self-hosted-vs-motherduck.md      # NEW (documents the detour)
│   ├── architecture.md
│   ├── runbook.md
│   └── cost-model.md
├── Makefile
├── README.md
└── CHANGELOG.md
```

Note that the Lightdash YAML for dimensions and metrics lives directly inside `transforms/dbt/models/` alongside each dbt model's `schema.yml`. Only dashboard-level configuration lives in `bi/lightdash/`. This is Lightdash's native pattern and reinforces "dbt is the semantic layer."

---

## 4. Terraform & AWS Infrastructure

> **Changes from v1:** the `metabase` Terraform module is replaced by a `lightdash` module that runs three containers in one ECS service (Lightdash app, app-Postgres, headless browser for screenshot/PDF generation). All other infra modules are unchanged.

### 4.1 Module breakdown

- **networking:** a single VPC per env (dev, prod). Two private subnets across AZs for Aurora and Fargate; one public subnet for the Lightdash ALB. Gateway VPC endpoint for S3 (free); interface endpoints for ECR, CloudWatch Logs, and Secrets Manager. NAT Gateway is the single biggest avoidable cost — VPC endpoints kill ~80% of NAT traffic.
- **storage:** three S3 buckets — `raw-data` (versioned, lifecycle to Glacier after 90d), `dbt-artifacts` (manifest.json for Lightdash to consume, run_results.json for dbt docs), `tf-state` (separately managed).
- **catalog:** Aurora Serverless v2 Postgres 16 with min capacity 0 ACU (scale-to-zero) and max 1 ACU. Single instance, no Multi-AZ for portfolio cost. Snapshots daily, retained 7 days.
- **ecr:** three private repos — `dlt-runner`, `dbt-runner`, and a mirror of `lightdash/lightdash`. Mirroring upstream images to ECR lets Fargate pull through VPC endpoints (no NAT needed for image pulls).
- **fargate-job:** reusable module accepting `(image_uri, command, schedule_expression, env, secrets, cpu, memory)`. Used by dlt and dbt-prod jobs.
- **lightdash:** ECS Fargate service running three containers in one task: lightdash (the main app), postgres (app DB, ~30 MB working set), and headless-chrome (for chart screenshots and PDF exports). 1 vCPU / 2 GB total. Behind ALB with HTTPS via ACM; CIDR allowlist on the listener for portfolio-mode access. Lightdash's own data persists in an EFS volume mounted to the postgres container so the task can be replaced without losing dashboards.
- **observability:** a single CloudWatch dashboard (Fargate task success/failure, Aurora ACU, S3 PUT/GET, Lightdash ALB 5xx). One billing alarm at $80.

### 4.2 Why three containers in one task, not three separate services

Lightdash recommends Kubernetes for production but is happy with Docker Compose for smaller deployments. The Compose file ships three services: app, app-postgres, headless-chrome. The cleanest ECS translation is one Task Definition with three containers sharing a network namespace. This mirrors the Compose layout 1:1, keeps inter-container traffic on localhost (no security group hops), and means the entire BI stack scales as one unit.

Trade-off: the app-Postgres is a co-located container, not RDS. For a portfolio project this is fine; for a real production deployment you'd promote app-Postgres to its own RDS instance. Document this trade-off in the runbook.

### 4.3 Environment strategy

Two envs: dev and prod. Same Terraform modules, different `.tfvars`. Dev runs on smaller resources (Aurora min/max 0/0.5 ACU, Lightdash ECS task halved). Dev S3 prefix is `raw-data-dev`; prod is `raw-data`. dbt environments map: GitHub Actions PR runs build into a per-PR schema in DuckLake and a Lightdash preview environment; merges to main trigger prod runs.

### 4.4 IAM / security

- Separate IAM roles for: GitHub Actions (OIDC federated, no long-lived keys), dlt task, dbt task, Lightdash task. Each role's policy is minimum required.
- All secrets in AWS Secrets Manager: NOAA API token, Aurora credentials, Lightdash secret key, Lightdash admin bootstrap password.
- S3 buckets: block all public access; bucket policies enforce TLS-only and account-only access.
- Aurora: no public access; SG restricts to Fargate task SGs. Lightdash task connects via the same DuckDB-with-DuckLake-attached pattern as dbt.

---

## 5. Extract & Load (dlt on Fargate)

> **Unchanged from v1.**

Two sources to start, both public, free, well-documented:

- **USGS Earthquake Catalog API** — geojson endpoint with magnitude, location, depth, time. Backfill: 2010–present. Incremental: query last-24h on each run.
- **NOAA Climate Data Online (CDO) v2 API** — daily summaries from selected stations. Free token in Secrets Manager. Backfill: 2015–present, paginated. Incremental: last 7 days.

Both are time-series and queryable by date range — ideal for demonstrating incremental loads, watermarks, and idempotent re-runs.

### 5.1 dlt configuration

- **Destination:** filesystem destination writing Parquet to S3.
- **Layout:** `{table_name}/year={year}/month={month}/day={day}/{load_id}.{ext}` — Hive-partitioned, DuckDB reads natively.
- **State:** dlt's incremental state stored in S3, keyed by pipeline+source. Survives Fargate task restarts.
- **Schema evolution:** configured to add new columns; CloudWatch metric alerts on schema drift.

### 5.2 The dlt-vs-DuckLake-write decision

dlt writes Parquet to S3 only. dlt does not write to DuckLake tables. Reasoning: bronze/silver/gold separation; single writer to the catalog (dbt); idempotent re-runs against immutable raw. Documented in ADR 0007.

---

## 6. BI Layer — Lightdash

> **This entire section is new.** v1's §6 was the Metabase-as-code problem; that problem disappears with Lightdash.

### 6.1 Why Lightdash

Lightdash reads the compiled dbt `manifest.json` directly and generates queryable data models ("Explores") from dbt models. Metrics and dimensions are defined in YAML alongside each dbt model. Dashboards are YAML files in the repo. The CLI (`lightdash deploy`, `lightdash preview`) handles applying changes to a target Lightdash instance. The result is the strongest "PR to prod" story available in OSS BI today.

Concretely, this means a single PR can: change a dbt model's logic, update its tests, redefine a metric in YAML, and modify a dashboard that uses that metric — and on merge to main the entire change deploys atomically.

### 6.2 The DuckDB target detail

Lightdash supports DuckDB as a dbt target. The Lightdash service connects to the same Aurora Postgres catalog that dbt uses, attaches the DuckLake catalog via the same `INSTALL ducklake / LOAD ducklake / ATTACH` pattern as the dbt macro, and queries the marts directly. There is exactly one source of truth for table definitions: the DuckLake catalog. Lightdash is a read-only consumer.

This is much cleaner than the typical lakehouse-plus-BI pattern where the BI tool has its own metadata that drifts from the warehouse's. With dbt + DuckLake + Lightdash, the dbt model is the metric definition, the metric definition is the API contract, and the API contract is what Lightdash renders.

### 6.3 Semantic layer mechanics

Inside each dbt model's `schema.yml`, you add Lightdash-specific YAML for metrics and dimensions. Example for a `fct_earthquakes` model:

```yaml
# transforms/dbt/models/marts/seismicity/_seismicity__models.yml
version: 2
models:
  - name: fct_earthquakes
    description: One row per recorded seismic event (USGS)
    meta:
      lightdash:
        joins:
          - join: dim_location
            sql_on: ${fct_earthquakes.location_id} = ${dim_location.location_id}
    columns:
      - name: event_id
        description: USGS event identifier
        tests: [unique, not_null]
        meta:
          dimension:
            type: string
            hidden: false
      - name: magnitude
        meta:
          dimension:
            type: number
          metrics:
            avg_magnitude:
              type: average
            max_magnitude:
              type: max
            event_count:
              type: count
```

This is the entire semantic layer. A change to `avg_magnitude` is a PR. A change to which columns are hidden from explorers is a PR. A change to the join graph is a PR. There is no UI to drift from.

### 6.4 Dashboard-as-code

Dashboards live in `bi/lightdash/dashboards/` as YAML. They reference saved charts (which are themselves YAML or built ad-hoc from the semantic layer). Sketch:

```yaml
# bi/lightdash/dashboards/seismicity_overview.yml
name: Seismicity Overview
description: USGS earthquake activity, last 90 days
tiles:
  - title: Magnitude distribution
    type: chart
    chart_ref: seismicity/magnitude_histogram
  - title: Events by region
    type: chart
    chart_ref: seismicity/events_by_region_map
  - title: Depth vs magnitude
    type: chart
    chart_ref: seismicity/depth_vs_magnitude_scatter
```

### 6.5 Preview environments per PR

Lightdash supports preview projects via `lightdash preview`. The `lightdash-deploy.yml` workflow creates a preview project on PR open, applies the PR's dashboards and dbt models, and posts a link as a PR comment. On merge, the PR's preview is destroyed and the changes are applied to prod via `lightdash deploy`. This is the same UX pattern Vercel made standard for frontend code, applied to BI.

### 6.6 ADR 0004 — Lightdash vs Evidence

The decision was between Lightdash (interactive, dbt-native semantic layer, server-based) and Evidence.dev (static-site BI, code-first reporting, no semantic layer). Lightdash wins for this project on three grounds:

- Interactive exploration is more useful in a 5-minute portfolio demo than static reports.
- The dbt-native semantic layer is a stronger "warehouse-native architecture" signal than a static-site generator.
- Lightdash's pattern (BI tool with PR-driven config) is closer to what mid-size companies actually use, so the patterns transfer to roles you're targeting.

Trade-offs accepted: Lightdash dashboards live in the Lightdash app DB, not as static files. The YAML in the repo is the source of truth, but the runtime state is in Postgres. This is fine but less pure than Evidence's "every artifact is a file" model.

---

## 7. Transformations (dbt + DuckLake)

> **Unchanged structurally from v1;** one addition: each model's `schema.yml` now also carries Lightdash dimension/metric YAML.

### 7.1 dbt-duckdb + ducklake

dbt-duckdb is the adapter. The ducklake extension is loaded in DuckDB at session start via a dbt `on-run-start` hook, which also issues the `ATTACH` for the DuckLake catalog (Aurora Postgres) and the `SET s3_*` credentials. A custom macro encapsulates this so it runs identically in CI (GitHub Actions), prod (Fargate), and Lightdash.

```sql
-- macros/attach_ducklake.sql (sketch)
{% macro attach_ducklake() %}
  INSTALL ducklake; LOAD ducklake;
  INSTALL postgres; LOAD postgres;
  INSTALL httpfs; LOAD httpfs;
  ATTACH 'ducklake:postgres:host={{ env_var("CATALOG_HOST") }}
    dbname=ducklake user={{ env_var("CATALOG_USER") }}
    password={{ env_var("CATALOG_PASSWORD") }}'
    AS lake (DATA_PATH 's3://{{ env_var("DATA_BUCKET") }}/lake/');
{% endmacro %}
```

### 7.2 Project layout

- **staging/** — one model per source table, materialized as DuckLake views. Reads raw S3 Parquet via DuckDB's `read_parquet`.
- **intermediate/** — joins, deduplication, type harmonization. DuckLake tables.
- **marts/** — Kimball-style. Two domains: seismicity, climate. Fact and dimension tables.
- **exposure/** — thin views surfaced to Lightdash. Separation keeps dashboard-specific shaping out of the canonical semantic layer.

### 7.3 Environments via DuckLake schemas

One catalog database with schema-per-env: `dev`, `prod`, and `ci_pr_<num>` for ephemeral PR builds. Lightdash preview projects point at the matching `ci_pr_<num>` schema, so a PR's dashboards see exactly the data the PR's transformations produced. PR schemas are dropped on PR close.

### 7.4 Tests and contracts

- Generic dbt tests on every model: `not_null` on grain columns, `unique` on PKs, `accepted_values` on category columns.
- Custom singular tests for domain rules: earthquake magnitudes within plausible range; station IDs match `dim_station`.
- dbt model contracts on all marts.
- Freshness checks on staging models against S3 timestamps.

---

## 8. CI/CD & PR-Driven Deploys

> **Changes from v1:** `metabase-sync.yml` replaced by `lightdash-deploy.yml`, which is significantly cleaner — Lightdash's CLI handles deploy and preview natively.

### 8.1 PR flow

- PR opened → `terraform-plan.yml` runs plan against changed env directories; comments plan output.
- PR opened → `dlt-build-push.yml` builds image, runs unit tests against dlt sources (mocked HTTP).
- PR opened → `dbt-ci.yml` creates `ci_pr_<num>` schema, runs `dbt build` with `--vars 'last_n_days: 30'`, posts summary.
- PR opened → `lightdash-deploy.yml` runs `lightdash preview`, creating a preview project on the prod Lightdash instance pointing at `ci_pr_<num>`; posts the preview URL as a PR comment.

### 8.2 Merge flow

- Merge to main → `terraform-apply.yml` applies prod env.
- Merge to main → dlt image promoted in ECR; next scheduled run picks it up.
- Merge to main → dbt prod schedule continues on cron; manual `workflow_dispatch` available.
- Merge to main → `lightdash-deploy.yml` runs `lightdash deploy` against prod, applying any changed dashboards/charts/semantic-layer YAML.

### 8.3 Authentication: GitHub OIDC, no long-lived keys

Configure the AWS account to trust GitHub's OIDC issuer. Each workflow assumes a narrow IAM role. No `AWS_ACCESS_KEY_ID` secrets stored in GitHub.

---

## 9. Cost Model (target: $50–80/mo idle)

> **Changes from v1:** the Metabase ECS service + RDS app DB combo (~$25/mo) is replaced by the Lightdash ECS task with co-located app-Postgres (~$15/mo) plus a small EFS volume (~$1/mo). Slight net savings.

| Component | Est. monthly | Notes |
|---|---|---|
| Aurora Serverless v2 (catalog) | $10–20 | Scale-to-zero idle; spikes during dbt runs |
| ECS Fargate (Lightdash, 24/7) | $13–17 | 1 vCPU / 2 GB; 3 containers in one task |
| EFS (Lightdash app-Postgres) | $1 | Tiny volume for dashboard state persistence |
| ECS Fargate (dlt, dbt scheduled) | $2–4 | Hourly USGS + nightly NOAA + nightly dbt |
| S3 storage + requests | $1–3 | Parquet compresses well; lifecycle to Glacier |
| ALB | $16 | Unavoidable for Lightdash HTTPS |
| VPC endpoints | $7 | Avoids NAT Gateway ($32/mo) — net saver |
| CloudWatch, ECR, Route 53, etc. | $3–5 | |
| **Total (steady state)** | **~$53–73** | Comfortably within budget |

**Levers if costs rise:** stop the Lightdash ECS service when not actively demoing and start on demand via a Lambda + cron (saves ~$15/mo); use CloudFront with a Lambda origin instead of ALB at low traffic (saves ~$10/mo); reserved capacity for Aurora once usage stabilizes.

---

## 10. Milestones

> **M4 changes the most** — replacing "build a custom YAML tool for Metabase" with "deploy Lightdash + author dashboards in YAML." Net time savings of ~1 week.

### M0 — Foundations (week 1)

- Create new AWS account, configure billing alerts, set up OIDC with GitHub.
- Bootstrap Terraform state backend (S3 + DynamoDB).
- Stand up empty repo with directory structure, Makefile, README skeleton.
- Write ADR 0001 (DuckLake vs Iceberg), 0006 (monorepo), and 0008 (self-hosted vs MotherDuck).

### M1 — Infra (week 2)

- Deploy `networking`, `storage`, `ecr`, `catalog` modules to dev.
- Manually verify: connect to Aurora from a developer session, write to S3, ECR repos exist.
- Promote to prod env (still empty workloads).

### M2 — dlt pipeline, USGS only (week 3)

- Build dlt source for USGS earthquake API.
- Containerize, push to ECR via GHA.
- Deploy `fargate-job` module for USGS hourly schedule.
- Verify Parquet appears in S3, partitioned correctly.
- Backfill 2010–present via one-shot manual task run.

### M3 — dbt + DuckLake bones (week 4)

- dbt project skeleton; `attach_ducklake` macro working both locally and in container.
- Staging models for USGS, materialized as DuckLake tables.
- First mart: `fct_earthquakes` + `dim_location` + `dim_date`.
- `dbt-ci.yml` working: opens PR-scoped schema, builds, tests, tears down.
- ADRs 0002, 0003, 0007 written based on what was actually built.

### M4 — Lightdash + first dashboards (week 5)

- Deploy Lightdash via Terraform module (3-container ECS task).
- Connect Lightdash to dbt repo and DuckDB-with-DuckLake-attached. Verify Lightdash queries hit the same DuckLake catalog dbt writes to.
- Add Lightdash dimension/metric YAML to `schema.yml` for `fct_earthquakes`.
- Author 2–3 dashboards in YAML: "Recent significant seismicity", "Magnitude distribution by region", "Depth vs magnitude scatter" (geophysics signature chart).
- Wire `lightdash-deploy.yml`: `lightdash preview` on PR, `lightdash deploy` on merge.
- ADR 0004 written: Lightdash vs Evidence trade-off.

### M5 — Add NOAA source (week 6)

- Second dlt source. Validates that `fargate-job` module is reusable.
- Second mart domain in dbt: `marts/climate`.
- Second Lightdash dashboard set.
- One cross-domain dashboard: "Earthquake events overlaid with regional weather" — your geophysics-portfolio signature artifact.

### M6 — Polish (week 7)

- All ADRs complete. Runbook complete. Cost model documented.
- CloudWatch dashboard and billing alarm verified.
- Architecture diagram (Excalidraw → SVG in repo).
- Recorded 5-minute demo video walking through a PR end-to-end.
- README hits all the right notes: thesis, architecture, getting-started, cost, ADRs index.

### v1.1 ideas (post-ship, optional)

- **Lightdash AI features** — Lightdash has an MCP server and AI agents that read the semantic layer; this is exactly the §7 thesis from the career memo ("data platform that AI agents can read") and is now a free upgrade rather than a separate Metabase MCP integration.
- Add OpenMetadata or DataHub for governance.
- Add a streaming source — USGS realtime feed; DuckLake's data inlining handles small-batch appends well.
- Multi-cloud port: same dbt project against Snowflake or BigQuery, Terraform module for the alternate backend.

---

## 11. Risks & Open Questions

- **DuckLake is two weeks into v1.0.** Genuine bugs are likely. Mitigation: stay on the latest DuckDB v1.5.x; follow the DuckLake GitHub issues; be willing to file bug reports (a portfolio plus).
- **Lightdash + DuckDB + DuckLake is a new combination.** Lightdash supports DuckDB, dbt-duckdb supports ducklake, but the three together at production volume have not been widely deployed yet. Build a single-model proof of concept early in M3 to find any sharp edges before designing the full project around it.
- **dbt-duckdb + ducklake interaction in Lightdash specifically:** Lightdash compiles dbt to its own SQL execution layer. Verify that Lightdash respects `on-run-start` hooks or that the equivalent ATTACH is wired into Lightdash's connection string. If not, fallback: a thin DuckDB proxy server (e.g., a tiny Postgres FDW or DuckDB HTTP server) between Lightdash and the DuckLake catalog.
- **ECS task with three co-located containers is non-standard.** Validate during M4 that container restarts don't lose Lightdash app state (EFS volume for app-Postgres should handle this; verify).
- **AWS cost overrun:** billing alarm at $80, hard cap at $150 (manual review trigger).

---

## 12. Writeup & Promotion Plan

From the career memo: public technical brand is the highest-ROI single career investment for the next two years. Concrete plan:

- Repo README is the front door. Lead with thesis, architecture diagram, and a five-line "why this exists" framing.
- One blog post on the central architectural decision: *"Building an open-source lakehouse on DuckLake v1.0 with dbt-native BI — what worked, what didn't."* 2,500–3,500 words. Include the cost model, the Lightdash-vs-Evidence ADR, and the seismicity-overlay dashboard screenshot.
- One narrower follow-up post: *"Lightdash + DuckLake + dbt: end-to-end PR-driven BI on a self-hosted lakehouse."* This combination is novel as of mid-2026 — likely the first public writeup.
- LinkedIn post linking to the repo and the architecture post; tag dlt, dbt, DuckDB, MotherDuck (DuckLake creators), Lightdash. These teams reshare these — measurable inbound.
- Submit a short talk to a meetup. The DuckDB + MotherDuck monthly events are an obvious fit; the Lightdash community Slack also has speaking opportunities.

---

## 13. Decisions Still Needed Before M0

- Public GitHub repo from day one, or private until v1 ships? **Recommendation: public.** The git history of an actively-built project is itself signal.
- Domain name for the live Lightdash / project home page (e.g. `ducklake.<yourdomain>.dev`)? Cheap; recommend buying it now.
- Active promotion on LinkedIn / blog, or rely on resume-link visibility only? Re-decide before M5; the writeup quality benefits from having an audience in mind.
- dbt 1.x or dbt Fusion (the new Rust-based engine)? Verify compatibility with both dbt-duckdb and Lightdash's dbt parser at the time of M3.

---

*— End of plan v2 —*
