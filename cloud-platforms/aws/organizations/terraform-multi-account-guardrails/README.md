# AWS Organizations: Terraform Multi-Account Guardrails

**What you'll learn:** expressing the same multi-account guardrail pattern as Terraform HCL
(`aws_organizations_policy`, `aws_organizations_policy_attachment`), using `for_each` over a local map so
adding a new guardrail later is a one-line diff instead of a copy-pasted resource block, the way a real
platform team manages a growing set of SCPs across a growing set of OUs.

**Prerequisites:** a sandbox AWS account that is either not yet part of any AWS Organization, or is already a
management account you're allowed to attach test SCPs in, Terraform >= 1.5, the `hashicorp/aws` provider
(~> 5.0).

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli) (used for verification, not the exercise itself)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
HCL. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: provider configuration, nothing built yet
start/         the naive "before" state: references your existing AWS Organization via a data source and
               manages one OU with ZERO custom SCPs; real Terraform, just missing the guardrail layer
QUESTION.md    the exercise: extend start/ with Terraform-managed SCPs
ANSWER.md      full reference HCL; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!NOTE]
> This example assumes your account is **already part of an AWS Organization** as its management account
> (either it always was, or you created one via this service group's `console-driven-` or `cli-driven-`
> sibling examples first). `data "aws_organizations_organization" "this" {}` will fail with an error if no
> organization exists yet; Terraform managing the organization's *creation* is deliberately out of scope, see
> `../TUTORIAL.md`'s "Accounts, the Management Account, and Member Accounts" section for why.

## Run it

```bash
cd start/
terraform init
terraform apply   # creates the northwind-workloads OU with no SCPs

# then open QUESTION.md and build complete/ in this example's own directory
```

## Clean up

```bash
cd complete/   # or start/, if you haven't built complete/ yet
terraform destroy
```

`terraform destroy` removes every SCP and the OU this example created. It never touches the AWS Organization
itself, or any other OU/account in it.
