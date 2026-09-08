# AWS Config: CLI-Driven Compliance Automation

**What you'll learn:** the exact same continuous-compliance + auto-remediation pattern as the
console-driven example, but scripted end-to-end with `aws configservice`: the form this takes once a
platform team wants it repeatable, reviewable, and runnable in CI rather than clicked by hand.

**Prerequisites:** a sandbox AWS account, AWS CLI v2 (`aws --version`; confirm you're on a recent v2,
older CLI versions don't support every flag used here), `jq` (used only to read your own account ID out
of command output, not required by the AWS CLI itself).

**Related tutorial:** [AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough with every exact command. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity, nothing else exists yet
start/         creates ONLY the deliberately public data bucket; everything else (delivery bucket,
               IAM roles, recorder, rule, remediation) is the exercise itself, all done via CLI
QUESTION.md    the exercise: script the entire Config setup with aws configservice commands
ANSWER.md      full reference walkthrough, every exact command, in order, with expected output
complete/      YOU build this: a shell script (or a directory of them) capturing every command you
               ran, so the whole setup is reproducible per QUESTION.md's acceptance criteria
```

> [!WARNING]
> This creates real, billed AWS resources. Use a sandbox account and follow "Clean up" below when done.

## Run it

```bash
aws sts get-caller-identity
chmod +x start/setup-vulnerable-bucket.sh
./start/setup-vulnerable-bucket.sh
# then work through QUESTION.md, building complete/ as you go
```

## Clean up

```bash
aws configservice stop-configuration-recorder --configuration-recorder-name cli-demo-recorder
aws configservice delete-configuration-recorder --configuration-recorder-name cli-demo-recorder
aws configservice delete-delivery-channel --delivery-channel-name cli-demo-channel
aws configservice delete-config-rule --config-rule-name s3-bucket-level-public-access-prohibited-cli-demo

aws s3 rb "s3://$(cat /tmp/aws-config-cli-demo-bucket-name)" --force
aws s3 rb "s3://$(cat /tmp/aws-config-cli-demo-delivery-bucket-name)" --force

aws iam delete-role-policy --role-name aws-config-cli-demo-recorder-role --policy-name aws-config-cli-demo-recorder-policy
aws iam delete-role --role-name aws-config-cli-demo-recorder-role
aws iam delete-role-policy --role-name aws-config-cli-demo-remediation-role --policy-name aws-config-cli-demo-remediation-policy
aws iam delete-role --role-name aws-config-cli-demo-remediation-role
```
