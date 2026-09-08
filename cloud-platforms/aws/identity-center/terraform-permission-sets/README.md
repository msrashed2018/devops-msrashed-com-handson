# IAM Identity Center: Terraform Permission Sets

**What you'll learn:** expressing the migration from a legacy IAM user to a centrally managed permission set as
Terraform HCL (`aws_ssoadmin_permission_set`, `aws_ssoadmin_account_assignment`,
`aws_identitystore_group`/`aws_identitystore_user`), so the migration is one reviewable diff (legacy resources
destroyed, Identity Center resources created) instead of a manual, easy-to-half-finish cutover.

**Prerequisites:** a sandbox AWS account with IAM Identity Center already enabled, Terraform >= 1.5, the
`hashicorp/aws` provider (~> 5.0).

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli) (used for verification, not the exercise itself)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
HCL. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: provider configuration, nothing built yet
start/         the naive "before" state: a real aws_iam_user with an access key, the legacy pattern this
               example migrates away from
QUESTION.md    the exercise: replace start/'s legacy user with Terraform-managed Identity Center resources
ANSWER.md      full reference HCL; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!NOTE]
> This example assumes **IAM Identity Center is already enabled** in your sandbox account (see
> [`../README.md`](../README.md)'s prerequisites). `data "aws_ssoadmin_instances" "this" {}` will return an
> empty list if it isn't, and every resource depending on it will fail to plan.

## Run it

```bash
cd start/
terraform init
terraform apply   # creates the legacy IAM user + access key (the "before" state)

# then open QUESTION.md and build complete/ in this example's own directory
```

## Clean up

```bash
cd complete/   # or start/, if you haven't built complete/ yet
terraform destroy
```

`terraform destroy` on `complete/` removes every Identity Center resource this example created. It never
touches the Identity Center instance itself, or any resource this example didn't create.
