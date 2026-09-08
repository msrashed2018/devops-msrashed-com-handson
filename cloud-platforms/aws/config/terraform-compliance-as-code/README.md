# AWS Config: Terraform Compliance as Code

**What you'll learn:** expressing the same continuous-compliance + auto-remediation pattern as Terraform
HCL (`aws_config_configuration_recorder`, `aws_config_config_rule`,
`aws_config_remediation_configuration`), so the account's compliance posture is itself version-controlled,
reviewable infrastructure, not a one-off script or a set of console clicks.

**Prerequisites:** a sandbox AWS account, Terraform >= 1.5, the `hashicorp/aws` provider (~> 5.0;
resource names verified against the current provider docs), the `hashicorp/random` provider (~> 3.6, for
a unique bucket suffix).

**Related tutorial:** [AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli) (used for drift verification, not the exercise itself)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference HCL. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: provider configuration, nothing built yet
start/         the naive "before" state: a plain aws_s3_bucket module, made public, with ZERO Config
               resources; real Terraform, just missing the compliance layer
QUESTION.md    the exercise: extend start/ with Terraform-managed AWS Config resources
ANSWER.md      full reference HCL; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!WARNING]
> `terraform apply` on `start/` and later `complete/` creates real, billed AWS resources. Use a sandbox
> account. This example was authored and syntax-checked with `terraform fmt -check`, but **not** run
> end-to-end against a live AWS account in this environment (no AWS credentials/network available while
> writing it). Run `terraform validate` and `terraform plan` yourself before `apply`, and treat the
> `ANSWER.md` HCL as a carefully-researched reference, not something guaranteed bug-free until you've
> actually run it.

## Run it

```bash
cd start/
terraform init
terraform apply   # creates the naive, un-monitored public bucket

# then open QUESTION.md and build complete/ in this example's own directory
```

## Clean up

```bash
cd complete/   # or start/, if you haven't built complete/ yet
terraform destroy
```

`terraform destroy` removes the S3 buckets, IAM roles, and Config resources it created. Config itself
does not need a separate manual stop/delete step when it was created (and is destroyed) by Terraform.
