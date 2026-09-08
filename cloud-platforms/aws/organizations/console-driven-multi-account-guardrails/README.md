# AWS Organizations: Console-Driven Multi-Account Guardrails

**What you'll learn:** building an organizational-unit structure and attaching service control policies (SCPs)
entirely through the AWS Organizations console, the way a platform engineer would explore and validate a new
guardrail interactively before codifying it (see the Terraform/CloudFormation siblings of this example) into
version control.

**Prerequisites:** a sandbox AWS account (ideally not yet part of any AWS Organization), console access with
permissions to administer AWS Organizations, AWS CLI v2 (used only to verify results, not to perform the
exercise).

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
console navigation. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity and whether you're already in an organization,
               nothing else exists yet
start/         a bootstrap script that creates the AWS Organization (if you don't already have one) and one
               "northwind-workloads" OU with zero custom SCPs attached; this is provisioning, not the
               exercise itself, which starts once this has run
QUESTION.md    the exercise: author and attach four SCPs to the OU, entirely via the AWS Organizations console
ANSWER.md      full reference walkthrough with exact current console navigation + CLI verification commands
complete/      YOU build this (there's nothing to "build" as files here: your own AWS account's Organizations
               configuration IS complete/; document what you configured in your own notes)
```

> [!NOTE]
> AWS Organizations is free (see `../TUTORIAL.md`'s "What It Costs"); this example creates no billed
> resources. The thing to be careful with is **scope**, not cost: every SCP you attach in this exercise is
> scoped to the dedicated `northwind-workloads` OU the bootstrap script creates, never to the organization
> root, so it can't affect any other account in your organization.

## Run it

```bash
aws sts get-caller-identity   # confirm you're pointed at the right sandbox account, per init/README.md
cd start && ./setup-baseline-org.sh   # creates the org (if needed) + the northwind-workloads OU

# then open QUESTION.md and work through the exercise in the AWS Organizations console
```

## Clean up

```bash
# Detach and delete every SCP you created, then delete the OU, via the console or:
aws organizations list-policies --filter SERVICE_CONTROL_POLICY --query "Policies[?starts_with(Name, 'northwind-')].Id" --output text
# for each policy id: aws organizations detach-policy --policy-id <id> --target-id <ou-id>
#                      aws organizations delete-policy --policy-id <id>
aws organizations delete-organizational-unit --organizational-unit-id <ou-id>
```

If the bootstrap script created a brand-new organization for you (you weren't already in one) and you want to
fully undo that too: `aws organizations delete-organization` only succeeds once every member account except
the management account itself has been removed, which this exercise never creates, so it's safe to run last.
