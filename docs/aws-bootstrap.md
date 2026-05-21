# AWS bootstrap checklist

This is the one-time, mostly-manual setup that has to happen before any of this project's Terraform can run. AWS does not expose a public API for creating a brand-new root account, so the first ~30 minutes are clicks in the web console. Everything after that is CLI.

Target region: **`us-west-2`** (Oregon). All cost estimates and resource names in the plan assume this region.

## 1. Create the AWS account (manual, browser)

1. Go to <https://aws.amazon.com/> and click **Create an AWS Account**.
2. Use a dedicated email address for the root user — _not_ a personal day-to-day account. A `+ducklake@…` alias is fine. Use a long, unique password and store it in your password manager.
3. Provide payment info (credit card). AWS will place and immediately reverse a small auth charge.
4. Phone verification: AWS calls or texts a code.
5. **Choose the Basic Support plan** (free). You can upgrade later.
6. Once the account is active, **log in to the root user one more time** to complete the next two steps, then leave root alone.

## 2. Lock down the root account (manual, console)

Treat the root user as a break-glass identity. Do not use it for day-to-day work.

1. Enable **MFA on the root user** (Security Credentials → Assign MFA device). Use a hardware key or TOTP app.
2. **Do not create access keys for root.** If any already exist from earlier signup flows, delete them.
3. Set the **account alias** (IAM dashboard → Account alias) to something memorable like `andrew-wilson-ducklake`. This shows up in the login URL.
4. Set a **billing alarm** preview — AWS Billing → Budgets → Create budget. The Terraform `observability` module (M6 polish) will manage this as code; setting a manual $80 budget now is a backup belt-and-suspenders.

> **Note on IAM Identity Center:** the AWS-recommended 2026 pattern is Identity Center (formerly SSO) for short-lived credentials. This project deliberately skips it: enabling Identity Center activates services that disqualify the account from AWS free-tier credits, which the cost model relies on. We use a plain IAM user with access keys instead. Revisit once free-tier credits are exhausted.

## 3. Create a CLI-capable admin identity (manual, console — last manual step)

1. In **IAM → Users**, create a user named `andrew-cli` (or similar). Skip console access — this is a CLI-only identity.
2. Attach the AWS-managed `AdministratorAccess` policy directly to the user.
3. On the user's **Security credentials** tab, create an access key. Select "Command Line Interface (CLI)" as the use case. Download the CSV and store the secret in your password manager immediately; AWS will not show it again.
4. Enable MFA on this user (the same TOTP entry can hold multiple seeds; add one for the IAM user alongside root).

## 4. Configure the AWS CLI (terminal)

```bash
aws configure --profile personal
# AWS Access Key ID:        <from the CSV above>
# AWS Secret Access Key:    <from the CSV above>
# Default region name:      us-west-2
# Default output format:    json
```

Then either set `AWS_PROFILE` or pass `--profile personal` on each command:

```bash
export AWS_PROFILE=personal
aws sts get-caller-identity   # should print the IAM user ARN
```

Access keys are long-lived. Rotate them every 90 days (`aws iam create-access-key` → swap → `aws iam delete-access-key`). When OIDC for GitHub Actions lands in a future milestone, that path will not need keys at all.

## 5. Bootstrap the Terraform state backend

```bash
make bootstrap.init
make bootstrap.plan
make bootstrap.apply
```

This creates the S3 bucket every downstream Terraform configuration will use for state. See `infra/terraform/bootstrap/README.md`.

## 6. Wire up GitHub Actions OIDC (M1 — not yet implemented)

Per plan §4.4 and §8.3, GitHub Actions authenticates to AWS via OIDC federation, not long-lived keys. This is provisioned as Terraform in the `infra/terraform/modules/oidc-github/` module (to be added in M1). Tracking note for that work:

- Create an IAM OIDC provider for `token.actions.githubusercontent.com` (thumbprint and audience documented in AWS docs).
- Create one IAM role per workflow (terraform-apply, dlt-build-push, dbt-prod, lightdash-deploy), trust policy scoped to `repo:AndrewLWilson/ducklake-portfolio:*` (further scoped to specific branches or environments where appropriate).
- Each role's permissions policy is the minimum that workflow needs.

## 7. Sanity checks before M1

After everything above:

```bash
aws sts get-caller-identity                          # confirm identity
aws s3 ls                                            # confirm at least the tfstate bucket exists
aws ec2 describe-regions --region us-west-2 --query 'Regions[?RegionName==`us-west-2`]'  # confirm region is enabled
```

If all three return cleanly, M0 is done from the AWS side. Move on to M1 (infra modules) per plan §10.
