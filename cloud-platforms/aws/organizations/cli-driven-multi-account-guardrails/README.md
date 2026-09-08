# AWS Organizations: CLI-Driven Multi-Account Guardrails

**What you'll learn:** authoring and attaching service control policies (SCPs) entirely through the AWS CLI
(`aws organizations`), the way a platform engineer scripts a guardrail rollout across many OUs at once rather
than clicking through the console for each one.

**Prerequisites:** a sandbox AWS account (ideally not yet part of any AWS Organization), AWS CLI v2 configured
with `organizations:*` permissions.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the full
reference CLI command sequence. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity and organization status, nothing else exists yet
start/         a bootstrap script that creates the AWS Organization (if needed) and one "northwind-workloads"
               OU with zero custom SCPs attached; this is provisioning, not the exercise itself
QUESTION.md    the exercise: author and attach four SCPs to the OU, entirely via the AWS CLI
ANSWER.md      full reference CLI command sequence; read after attempting, not before
complete/      YOU build this (there's nothing to "build" as files here: your own AWS account's Organizations
               configuration IS complete/; document what you ran in your own notes, e.g. a shell script)
```

> [!NOTE]
> AWS Organizations is free; this example creates no billed resources. Every SCP you attach here is scoped to
> the dedicated `northwind-workloads` OU, never the organization root.

## Run it

```bash
aws sts get-caller-identity   # confirm you're pointed at the right sandbox account, per init/README.md
cd start && ./setup-baseline-org.sh   # creates the org (if needed) + the northwind-workloads OU

# then open QUESTION.md and work through the exercise with `aws organizations` commands
```

## Clean up

```bash
OU_ID="$(cat /tmp/aws-org-demo-ou-id)"
for name in northwind-deny-leave-org northwind-deny-disable-cloudtrail northwind-region-restriction northwind-root-lockdown; do
  POLICY_ID="$(aws organizations list-policies --filter SERVICE_CONTROL_POLICY --query "Policies[?Name=='${name}'].Id" --output text)"
  [ -n "${POLICY_ID}" ] && aws organizations detach-policy --policy-id "${POLICY_ID}" --target-id "${OU_ID}"
  [ -n "${POLICY_ID}" ] && aws organizations delete-policy --policy-id "${POLICY_ID}"
done
aws organizations delete-organizational-unit --organizational-unit-id "${OU_ID}"
```
