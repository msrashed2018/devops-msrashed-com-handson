# AWS Organizations: CloudFormation Multi-Account Guardrails

**What you'll learn:** the same multi-account guardrail pattern expressed as a native AWS CloudFormation
stack (`AWS::Organizations::OrganizationalUnit`, `AWS::Organizations::Policy`), the AWS-native
infrastructure-as-code path many enterprises standardize on for zero third-party provider dependency and
first-class AWS support.

**Prerequisites:** a sandbox AWS account that is either not yet part of any AWS Organization, or is already a
management account you're allowed to attach test SCPs in, AWS CLI v2 (used to deploy the stack via `aws
cloudformation deploy`), or the CloudFormation console if you prefer deploying that way.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
CloudFormation template. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: an empty, deployable stack, nothing built yet
start/         the naive "before" state: creates the northwind-workloads OU with ZERO custom SCPs, deployed
               against your existing organization's root (passed as a parameter)
QUESTION.md    the exercise: extend start/ into a CFN stack that also provisions four SCPs
ANSWER.md      full reference CloudFormation template; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!NOTE]
> This example assumes your account is **already part of an AWS Organization** as its management account.
> Get your organization's root ID first with `aws organizations list-roots --query "Roots[0].Id" --output
> text`; you'll pass it as the `OrganizationRootId` parameter when deploying.

## Run it

```bash
ROOT_ID="$(aws organizations list-roots --query "Roots[0].Id" --output text)"

aws cloudformation deploy \
  --template-file start/template.yaml \
  --stack-name northwind-analytics-org-baseline \
  --parameter-overrides OrganizationRootId="${ROOT_ID}"

# then open QUESTION.md and build complete/template.yaml
```

## Clean up

```bash
aws cloudformation delete-stack --stack-name northwind-analytics-org-baseline
aws cloudformation delete-stack --stack-name northwind-analytics-org-guardrails
```

CloudFormation detaches and deletes every SCP it created and removes the OU automatically. It never touches
the AWS Organization itself, since this example never created one.
