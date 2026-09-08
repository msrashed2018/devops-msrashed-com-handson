# AWS Config: CloudFormation Compliance as Code

**What you'll learn:** the same continuous-compliance + auto-remediation pattern as the Terraform
example, expressed as a native AWS CloudFormation stack (`AWS::Config::ConfigurationRecorder`,
`AWS::Config::ConfigRule`, `AWS::Config::RemediationConfiguration`): the AWS-native infrastructure-as-code
path many enterprises standardize on instead of (or alongside) Terraform, for zero third-party provider
dependency and first-class AWS support/StackSets integration.

**Prerequisites:** a sandbox AWS account, AWS CLI v2 (used to deploy the stack via `aws cloudformation
deploy`), or the CloudFormation console if you prefer deploying that way.

**Related tutorial:** [AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference CloudFormation template. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: an empty, deployable stack, nothing built yet
start/         the naive "before" state: a plain AWS::S3::Bucket, made public, ZERO Config resources
QUESTION.md    the exercise: extend start/ into a CFN stack that also provisions AWS Config
ANSWER.md      full reference CloudFormation template; read after attempting, not before
complete/      YOU build this (per QUESTION.md); not pre-provided
```

> [!WARNING]
> `aws cloudformation deploy` creates real, billed AWS resources. Use a sandbox account. This template
> was authored against the current `AWS::Config::*` CloudFormation resource schema and syntax-checked
> (YAML parses cleanly with CFN intrinsic tags), but **not** run end-to-end against a live AWS account in
> this environment (no AWS credentials/network available while writing it). Run
> `aws cloudformation validate-template` and review the change set yourself before deploying.

## Run it

```bash
aws cloudformation deploy \
  --template-file start/template.yaml \
  --stack-name northwind-analytics-exports-baseline \
  --capabilities CAPABILITY_NAMED_IAM

# then open QUESTION.md and build complete/template.yaml
```

## Clean up

```bash
aws cloudformation delete-stack --stack-name northwind-analytics-exports-baseline
aws cloudformation delete-stack --stack-name northwind-analytics-config-compliance
```

CloudFormation deletes everything it created, including the S3 buckets, IAM roles, and Config resources.
Empty each S3 bucket first if `delete-stack` reports it can't delete a non-empty bucket
(`aws s3 rm s3://<bucket> --recursive`).
