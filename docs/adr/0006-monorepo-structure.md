# ADR 0006 — Monorepo over multi-repo

**Status:** Accepted
**Date:** 2026-05-20
**Deciders:** Andrew Wilson

## Context

The project spans five distinct layers — infrastructure (Terraform), extract/load (dlt), transformations (dbt), BI (Lightdash YAML), and CI/CD (GitHub Actions workflows). Each layer is its own toolchain with its own lifecycle, testing patterns, and release cadence. The classic question: one repo or many?

A multi-repo approach (one per layer) has appeal — clearer ownership boundaries, smaller blast radius per PR, simpler CI per repo. But it also fragments the story: a dashboard change, a metric redefinition, and the dbt model the metric reads from now live in three repos. Reviewers need to chase changes across them. The PR-to-prod narrative — central to this project's thesis — fragments along with them.

## Decision

Use a **single monorepo** containing all five layers, with clear top-level directories per layer.

## Rationale

- **One PR can describe one change, end to end.** A change to a dbt model, its metric definition, the dashboard that uses it, and (if needed) the Terraform that provisions a new table all live in the same PR. Reviewers see the full slice; reverts roll back the whole story atomically.
- **Story coherence is the point of this project.** The portfolio thesis is "warehouse-native, composable, PR-driven end-to-end." A multi-repo split would obscure that.
- **Single CI orchestrator.** GitHub Actions can detect which paths changed in a PR (`paths:` filter) and run only the relevant workflows, so the CI cost of a monorepo isn't materially higher than the sum of separate repos' CI.
- **Shared docs and ADRs.** Architecture decisions live alongside the code they govern. No cross-repo drift between an ADR and the layer it describes.
- **Onboarding.** A reviewer (or hiring manager) can clone one repo and read the whole system. No "but the actual dbt project is over here" detours.

## Trade-offs and risks accepted

- **Blast radius per PR is larger.** A bad merge to `main` can touch infra, transforms, and BI simultaneously. Mitigation: per-layer required checks (terraform plan, dbt build, lightdash preview) must all pass before merge; CODEOWNERS rules can constrain who reviews what (not needed for a solo project, but documented for future readers).
- **CI complexity.** `paths:` filters and per-layer workflows add up. Mitigation: each workflow has a single responsibility and lives in `.github/workflows/<layer>-<verb>.yml`; the naming convention itself is the index.
- **Tooling-version sprawl.** Different layers want different Python/Terraform/Node versions. Mitigation: a single `.tool-versions` (or per-layer equivalents) at the repo root pins each toolchain; CI installs explicitly from the pinned versions.
- **Repo size growth.** Not a near-term concern for this workload; the only artifact that could balloon is dbt's `target/` directory, which is gitignored.

## Alternatives considered

- **Multi-repo, one per layer.** Cleaner per-layer boundaries; loses the "PR-to-prod end-to-end" narrative; doubles the operational overhead of branch protection, secrets, and OIDC roles per repo.
- **Two repos: `infra/` and `app/` (everything else).** A common compromise. Rejected because the BI semantic layer lives in dbt model YAML — splitting BI from dbt would not work without inventing duplicate files in both repos.

## Consequences

- Top-level directories (`infra/`, `pipelines/`, `transforms/`, `bi/`, `docs/`, `.github/`) are the project's primary navigation aid. They are referenced by name in the README, the project plan, and CI workflow filenames.
- Every CI workflow uses GitHub Actions `paths:` filters so only the layers a PR touches actually run. This is enforced not as a convention but as the literal definition of each workflow.
- A future decision to split a layer out (e.g., publishing the dlt sources as a standalone package) is straightforward: extract a subtree to a new repo, keep a slim glue layer here. The monorepo choice does not foreclose that.

## References

- Project plan §3 (Repository Layout).
