# ADR 0008 — Self-hosted DuckLake on AWS vs MotherDuck

**Status:** Accepted
**Date:** 2026-05-20
**Deciders:** Andrew Wilson

## Context

Two viable deployment paths for the lakehouse:

1. **Self-hosted on AWS** (the v2 plan): dlt on Fargate, S3 for Parquet, Aurora Serverless v2 Postgres as the DuckLake catalog, ECS-hosted Lightdash. Everything OSS, everything in IaC.
2. **MotherDuck** as both catalog host (their hosted DuckLake) and, via the Dives BI feature, dashboarding.

A brief detour explored option 2 because MotherDuck is the company behind DuckDB and DuckLake, and a hosted-everything path would dramatically cut operational surface area. Three findings closed that path.

## Decision

Build on the **self-hosted-on-AWS** path. Do not adopt MotherDuck for the lakehouse, catalog, or BI tier.

## Rationale

- **Free-tier economics tightened.** Early 2026 changes removed the $25 prepaid tier and capped the free workspace at three users. The remaining free tier is workable for short demos but not for "leave a portfolio site running for hiring managers to poke at." Beyond the free tier, costs climb above the project's $40–100/mo target quickly.
- **Terms-of-service restriction on public sharing.** MotherDuck's Free Account terms restrict use to internal business purposes. A public-portfolio project where strangers can click into Lightdash and explore the data is not a fit. Reading the terms strictly, even sharing a query-result screenshot from the free tier in a public blog post is in a grey area.
- **Spec lag.** MotherDuck's hosted DuckLake was on v0.4 at the time of the decision while the open-source DuckLake spec hit v1.0 on April 13, 2026. The whole point of the project is to demonstrate working on the *current* version of the spec; building against a back-version managed service would invert the value proposition.
- **Architectural honesty.** Self-hosting matches the project's "no managed black boxes; every layer is OSS and in IaC" thesis. Using MotherDuck would require a footnote in every architectural discussion ("...except the catalog, which we use a managed service for"); that footnote materially weakens the story.

## Trade-offs and risks accepted

- **Operational burden.** Running Aurora Serverless v2, three Fargate workloads, ECR mirroring, and ECS-hosted Lightdash is substantially more moving parts than "point MotherDuck at S3." For a portfolio project this is a feature, not a bug — the surface area *is* the demonstration.
- **Cost.** ~$53–73/mo idle (see plan §9) versus what could have been ~$0/mo on MotherDuck's free tier. Accepted as the cost of producing a deployable, public, self-contained system.
- **No "managed upgrade" path for DuckLake/DuckDB.** When DuckLake v1.1 ships, this project upgrades by bumping a Terraform variable and redeploying; MotherDuck would have handled it. The upside is that the upgrade path is itself visible in the git history (a PR, a CHANGELOG entry, an ADR if behavior changed).
- **No multi-region story for free.** MotherDuck handles geo-distribution; this project does not. Out of scope for a portfolio; documented as a future v1.1 idea.

## Alternatives considered

- **Hybrid: self-host the catalog and S3, use MotherDuck for compute only.** Defeats the cost benefit (you're paying for both Aurora and MotherDuck), keeps the ToS issue, and adds an extra network hop. Rejected.
- **Self-host the catalog and Lightdash, but use MotherDuck for *dev only*.** Plausible — dev runs on the free tier, prod self-hosted. Rejected to keep dev and prod identical: every environment-divergent thing in this stack is a future debugging trap.

## Consequences

- The Terraform `catalog/` module provisions Aurora Serverless v2; there is no "managed catalog" path.
- The Lightdash module runs on ECS; the project never depends on Dives or any MotherDuck UI.
- If MotherDuck's terms loosen or their hosted DuckLake catches up to spec v1.0+, this decision should be revisited — but the bar to revisit is "the architectural-honesty argument fails," not "MotherDuck got cheaper."

## References

- Project plan §0 ("What Changed Since v1"), Decision 2.
- MotherDuck pricing and terms as of mid-2026 — link to be added once a stable canonical version exists.
