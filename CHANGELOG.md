# Changelog

All notable changes to this project will be documented here. Format loosely follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added

- M0 foundations: repo skeleton, top-level directory structure for `infra/`, `pipelines/`, `transforms/`, `bi/`, `docs/`, and `.github/workflows/`.
- ADRs 0001 (DuckLake vs Iceberg), 0006 (monorepo structure), 0008 (self-hosted vs MotherDuck).
- Terraform state-backend bootstrap module under `infra/terraform/bootstrap/` (S3 with native locking).
- AWS bootstrap checklist at `docs/aws-bootstrap.md`.
- `Makefile` with placeholders for the per-layer commands that future milestones will fill in.

[Unreleased]: https://github.com/AndrewLWilson/ducklake-portfolio/compare/HEAD...HEAD
