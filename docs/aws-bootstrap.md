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
4. Set a **billing alarm** preview — AWS Billing → Budgets → Create budget. The Terraform `observability` module (M1) will manage this as code; setting a manual $80 budget now is a backup belt-and-suspenders.
5. Enable **IAM Identity Center** (formerly AWS SSO) in `us-west-2`. This is the modern, OIDC-friendly way to issue per-user/per-role short-lived credentials.

## 3. Create a CLI-capable admin identity (manual, console — last manual step)

The cleanest 2026 pattern: IAM Identity Center user → permission set with `AdministratorAccess` → assigned to this account. No long-lived IAM access keys anywhere.

1. In IAM Identity Center, create a user for yourself (e.g. `andrew`). Verify via the activation email.
2. Create a permission set named `AdminAccess` with the AWS-managed `AdministratorAccess` policy attached. Session duration: 4 hours.
3. Assign the `andrew` user to this AWS account with the `AdminAccess` permission set.

## 4. Configure the AWS CLI (terminal)

Once Identity Center is wired up:

```bash
aws configure sso
# SSO start URL:   https://<your-identity-center-portal>.awsapps.com/start
# SSO Region:      us-west-2
# pick: AdminAccess permission set, ducklake account
# CLI default region: us-west-2
# CLI default output: json
# CLI profile name:   ducklake
```

Then either set `AWS_PROFILE` or pass `--profile ducklake` on each command:

```bash
export AWS_PROFILE=ducklake
aws sts get-caller-identity   # should print the IAM Identity Center role ARN
```

To refresh the SSO session when it expires:

```bash
aws sso login --profile ducklake
```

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
