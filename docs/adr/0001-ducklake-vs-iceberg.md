# ADR 0001 — DuckLake vs Iceberg for the open table format

**Status:** Accepted
**Date:** 2026-05-20
**Deciders:** Andrew Wilson

## Context

The project needs an open table format on S3 that supports schema evolution, time travel, ACID transactions, and is queryable by DuckDB (the chosen compute engine for dbt and Lightdash). The two viable candidates in mid-2026 are Apache Iceberg and DuckLake.

Iceberg is the de facto standard in 2026: mature, broad engine support (Spark, Trino, Flink, Snowflake, Athena, DuckDB), and battle-tested at petabyte scale. Its metadata layer is a tree of JSON/Avro files in object storage, optionally fronted by a catalog service (Glue, Nessie, REST catalog, Polaris).

DuckLake (spec v1.0, released April 13, 2026) takes a deliberately different approach: rather than encoding metadata as a layered tree of files in object storage, it puts the catalog in a transactional SQL database (Postgres, SQLite, or MotherDuck) and keeps only the Parquet data in object storage. The result is a single source of truth for catalog state, snapshot semantics that come "for free" from the catalog DB's transactions, and dramatically simpler operations — no manifest list compaction, no orphan-file cleanup, no catalog reconciliation.

## Decision

Use **DuckLake** with Aurora Serverless v2 Postgres as the catalog.

## Rationale

- **Architectural fit.** A single Postgres catalog plus Parquet in S3 is the smallest possible coherent lakehouse. It matches the project's "warehouse-native, composable, no managed black boxes" thesis better than Iceberg's metadata-tree approach.
- **DuckDB-native.** DuckLake's reference implementation is the DuckDB `ducklake` extension. dbt-duckdb and Lightdash (via its DuckDB target) both connect through the same extension. Iceberg works via DuckDB too, but DuckLake is the first-class path.
- **Timeliness.** DuckLake v1.0 shipped April 13, 2026. Building on a freshly stable spec is a stronger portfolio signal than building on yesterday's defaults; the seam between v1.0 and broad adoption is exactly where novel public writeups land.
- **Operational simplicity.** No manifest-list compaction job. No orphan-file cleanup. No external catalog service beyond Aurora. Snapshot isolation is whatever Postgres gives you.
- **Cost.** Aurora Serverless v2 with min-capacity 0 ACU costs ~$10–20/mo idle, which is in budget for this project. An Iceberg deployment would likely add Nessie or Polaris (extra container) or rely on Glue Data Catalog (managed, but extra moving piece).

## Trade-offs and risks accepted

- **Maturity gap.** Iceberg has years of production-scale experience; DuckLake has weeks. Genuine bugs are likely in the early months post-v1.0. Mitigation: pin DuckDB and the ducklake extension versions explicitly; track DuckLake GitHub issues; be willing to file bug reports (a portfolio plus).
- **Ecosystem breadth.** Iceberg is queryable from essentially every modern engine; DuckLake is currently queryable mainly from DuckDB (with Spark and Trino connectors in development). For this project, DuckDB is the only compute engine that matters, so this constraint is acceptable. A future "multi-cloud port" or "Spark compatibility" task would need to revisit this.
- **Catalog as bottleneck.** Every read against a DuckLake table consults the Postgres catalog. At very high QPS this becomes a hot path. For a portfolio workload (low QPS, batch dbt + interactive BI on small data) this is irrelevant. For a real production workload at scale you'd reach for read replicas or a connection pooler.
- **Lock-in risk.** Limited; DuckLake stores data as standard Parquet in S3, so a future migration to Iceberg would be a metadata-replay exercise, not a data rewrite.

## Alternatives considered

- **Apache Iceberg + Glue Data Catalog.** Mature and broadly compatible, but Glue Data Catalog is a managed black box that conflicts with the project's "every layer is OSS" thesis. Costs are also higher once Glue API calls and Nessie/Polaris compute are added.
- **Delta Lake.** Strong on Databricks/Spark; DuckDB read support has been improving but write support is weaker than for Iceberg or DuckLake.
- **Hudi.** Mature for upsert-heavy CDC workloads; the project's workload is append-mostly time-series, so Hudi's strengths don't apply.

## Consequences

- The Terraform `catalog/` module provisions Aurora Serverless v2, not a Glue Data Catalog database.
- The `attach_ducklake` dbt macro becomes the single point where DuckDB sessions wire up the catalog and S3 credentials. It is reused identically in CI (GitHub Actions), prod (Fargate), and Lightdash.
- All ADRs that follow assume DuckLake; if this decision is reversed later, the storage layout (`s3://<bucket>/lake/...`) and the macro change but downstream dbt model SQL does not.

## References

- [DuckLake spec v1.0 announcement](https://duckdb.org/2026/04/13/ducklake-v1-released.html) (April 13, 2026) — author's note: replace with the actual canonical link when public
- Project plan §1.2 (locked-in decisions) and §11 (risks).
