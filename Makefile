# DuckLake Portfolio — top-level Makefile
#
# Most targets are placeholders for milestones M1+ and will be wired up as each
# layer comes online. Until then they document the intended commands and surface
# them via `make help`.

SHELL := /bin/bash
.DEFAULT_GOAL := help

AWS_REGION ?= us-west-2
ENV ?= dev

# ─── Help ─────────────────────────────────────────────────────────────────────

.PHONY: help
help: ## Show available targets
	@awk 'BEGIN {FS = ":.*##"; printf "Usage: make \033[36m<target>\033[0m\n\nTargets:\n"} \
		/^[a-zA-Z_.-]+:.*?##/ { printf "  \033[36m%-28s\033[0m %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

# ─── Terraform: bootstrap (state backend) ─────────────────────────────────────

.PHONY: bootstrap.init bootstrap.plan bootstrap.apply
bootstrap.init: ## Initialize the state-backend bootstrap module (local backend)
	cd infra/terraform/bootstrap && terraform init

bootstrap.plan: ## Plan the state-backend bootstrap (S3 + native locking)
	cd infra/terraform/bootstrap && terraform plan -var="aws_region=$(AWS_REGION)"

bootstrap.apply: ## Apply the state-backend bootstrap (creates S3 state bucket)
	cd infra/terraform/bootstrap && terraform apply -var="aws_region=$(AWS_REGION)"

# ─── Terraform: per-env ───────────────────────────────────────────────────────
#
# The state bucket name is `ducklake-portfolio-tfstate-<account_id>` (created by
# the bootstrap module). tf.init resolves the account id at runtime so the
# backend config doesn't need to be edited per developer/account.

TFSTATE_BUCKET = ducklake-portfolio-tfstate-$(shell aws sts get-caller-identity --query Account --output text 2>/dev/null)

.PHONY: tf.init tf.plan tf.apply tf.fmt tf.validate tf.output
tf.init: ## terraform init for ENV (default: dev). Usage: make tf.init ENV=prod
	@test -n "$$(aws sts get-caller-identity --query Account --output text 2>/dev/null)" || \
		{ echo "ERROR: AWS credentials not available. Set AWS_PROFILE=personal (or run 'aws configure --profile personal')."; exit 1; }
	cd infra/terraform/envs/$(ENV) && terraform init -reconfigure \
		-backend-config="bucket=$(TFSTATE_BUCKET)"

tf.plan: ## terraform plan for ENV
	cd infra/terraform/envs/$(ENV) && terraform plan

tf.apply: ## terraform apply for ENV
	cd infra/terraform/envs/$(ENV) && terraform apply

tf.output: ## terraform output for ENV
	cd infra/terraform/envs/$(ENV) && terraform output

tf.fmt: ## Format all Terraform files in place
	terraform fmt -recursive infra/terraform

tf.validate: ## terraform validate for ENV (no backend, no credentials needed)
	cd infra/terraform/envs/$(ENV) && terraform init -backend=false -input=false >/dev/null && terraform validate

# ─── dlt (M2) ─────────────────────────────────────────────────────────────────

.PHONY: dlt.run dlt.test dlt.build
dlt.run: ## Run the dlt pipeline locally (placeholder until M2)
	@echo "TODO M2: cd pipelines/dlt && python pipelines/run_pipeline.py"

dlt.test: ## Run dlt unit tests (placeholder until M2)
	@echo "TODO M2: cd pipelines/dlt && pytest"

dlt.build: ## Build the dlt container image (placeholder until M2)
	@echo "TODO M2: docker build -t dlt-runner pipelines/dlt"

# ─── dbt (M3) ─────────────────────────────────────────────────────────────────

.PHONY: dbt.build dbt.test dbt.docs
dbt.build: ## dbt build (placeholder until M3)
	@echo "TODO M3: cd transforms/dbt && dbt build --target $(ENV)"

dbt.test: ## dbt test (placeholder until M3)
	@echo "TODO M3: cd transforms/dbt && dbt test --target $(ENV)"

dbt.docs: ## dbt docs generate (placeholder until M3)
	@echo "TODO M3: cd transforms/dbt && dbt docs generate"

# ─── Lightdash (M4) ───────────────────────────────────────────────────────────

.PHONY: lightdash.preview lightdash.deploy
lightdash.preview: ## lightdash preview against current branch (placeholder until M4)
	@echo "TODO M4: cd bi/lightdash && lightdash preview"

lightdash.deploy: ## lightdash deploy to prod (placeholder until M4)
	@echo "TODO M4: cd bi/lightdash && lightdash deploy"
