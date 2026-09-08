# AWS Config: Console-Driven Compliance Setup

**What you'll learn:** enabling AWS Config, adding a managed compliance rule, and wiring up automatic
remediation, entirely through the AWS Management Console: the way most engineers first encounter Config
before ever scripting it.

**Prerequisites:** a sandbox AWS account (do not use a shared production account), AWS CLI v2 (used only
for the `start/` bootstrap script and for verifying each console step; the exercise itself is
console-driven), an IAM identity with permission to manage S3, IAM, Config, and Systems Manager.

**Related tutorial:** [AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough (including the exact current console navigation). Do the exercise yourself before
reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity, nothing else exists yet
start/         a bootstrap script that creates the deliberately public S3 bucket and the two IAM
               roles Config needs (a ConfigRole for recording, an automation role for remediation);
               this is provisioning, not the exercise itself, which starts once this has run
QUESTION.md    the exercise: enable Config, add the managed rule, wire remediation, all via Console
ANSWER.md      full reference walkthrough with exact console navigation + CLI verification commands
complete/      YOU build this (there's nothing to "build" as files here: your own AWS account's
               Config configuration IS complete/; document what you configured in your own notes)
```

> [!WARNING]
> This creates real, billed AWS resources (an S3 bucket, IAM roles, an AWS Config recorder that bills
> per configuration item and per rule evaluation). Use a sandbox account and follow "Clean up" below when
> you're done.

## Run it

```bash
# 1. Confirm your AWS CLI identity and target account/region
aws sts get-caller-identity
aws configure get region

# 2. Bootstrap the deliberately-vulnerable starting state
chmod +x start/setup-vulnerable-bucket.sh
./start/setup-vulnerable-bucket.sh

# 3. Open QUESTION.md and work through it in the AWS Console
```

## Clean up

```bash
# Stop and delete the Config recorder + delivery channel (console: Config > Settings > Delete),
# or via CLI:
aws configservice stop-configuration-recorder --configuration-recorder-name default
aws configservice delete-configuration-recorder --configuration-recorder-name default
aws configservice delete-delivery-channel --delivery-channel-name default

# Empty and delete both S3 buckets (the data bucket and the Config delivery bucket)
aws s3 rb "s3://$(cat /tmp/aws-config-demo-bucket-name)" --force
aws s3 rb "s3://$(cat /tmp/aws-config-demo-delivery-bucket-name)" --force

# Delete the two IAM roles created by start/setup-vulnerable-bucket.sh
aws iam delete-role-policy --role-name aws-config-demo-recorder-role --policy-name aws-config-demo-recorder-policy
aws iam delete-role --role-name aws-config-demo-recorder-role
aws iam delete-role-policy --role-name aws-config-demo-remediation-role --policy-name aws-config-demo-remediation-policy
aws iam delete-role --role-name aws-config-demo-remediation-role
```
