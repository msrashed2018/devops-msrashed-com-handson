# IAM Identity Center: CloudFormation Permission Sets

**What you'll learn:** the same legacy-user-to-Identity-Center migration expressed as a native AWS
CloudFormation stack (`AWS::IdentityStore::Group`, `AWS::IdentityStore::User`, `AWS::SSO::PermissionSet`,
`AWS::SSO::Assignment`), the AWS-native infrastructure-as-code path with no third-party provider dependency.

**Prerequisites:** a sandbox AWS account with IAM Identity Center already enabled, AWS CLI v2 (used to deploy
the stack via `aws cloudformation deploy`), or the CloudFormation console if you prefer deploying that way.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
CloudFormation template. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: an empty, deployable stack, nothing built yet
start/         the naive "before" state: a real AWS::IAM::User with an access key, the legacy pattern this
               example migrates away from
QUESTION.md    the exercise: add the Identity Center replacement and remove the legacy user resources
ANSWER.md      full reference CloudFormation template; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!NOTE]
> This example assumes **IAM Identity Center is already enabled** in your sandbox account. Get your instance
> ARN and identity store ID first: `aws sso-admin list-instances --query "Instances[0]"`; you'll pass both as
> parameters when deploying `complete/`.

## Run it

```bash
aws cloudformation deploy \
  --template-file start/template.yaml \
  --stack-name northwind-analytics-identity-center-legacy-baseline \
  --capabilities CAPABILITY_NAMED_IAM

# then open QUESTION.md and build complete/template.yaml
```

## Clean up

```bash
aws cloudformation delete-stack --stack-name northwind-analytics-identity-center-migration
aws cloudformation delete-stack --stack-name northwind-analytics-identity-center-legacy-baseline
```

CloudFormation removes every Identity Center resource the first stack created, and the legacy IAM user and its
access key from the second. Neither stack touches the IAM Identity Center instance itself.
