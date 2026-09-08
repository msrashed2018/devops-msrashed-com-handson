# IAM Identity Center: Console-Driven Permission Sets

**What you'll learn:** replacing a long-lived-access-key IAM user with a centrally managed IAM Identity Center
permission set and account assignment, entirely through the AWS console, the way a platform engineer would
explore the Identity Center console before codifying the same setup as Terraform/CloudFormation (see this
example's siblings).

**Prerequisites:** a sandbox AWS account, console access with permissions to administer IAM Identity Center
and IAM, AWS CLI v2 (used to bootstrap the legacy baseline and to verify results, not to perform the exercise
itself).

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the reference
console navigation. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity and whether IAM Identity Center is already
               enabled, nothing else exists yet
start/         a bootstrap script that creates a legacy IAM user with a real access key, the deliberately
               naive "before" state; this is provisioning, not the exercise itself
QUESTION.md    the exercise: build the Identity-Center-native replacement and decommission the legacy user,
               entirely via the AWS console
ANSWER.md      full reference walkthrough with exact current console navigation + CLI verification commands
complete/      YOU build this (there's nothing to "build" as files here: your own AWS account's Identity
               Center configuration IS complete/; document what you configured in your own notes)
```

> [!NOTE]
> IAM Identity Center is free (see `../TUTORIAL.md`'s "What It Costs"); this example creates no billed
> resources. The thing to actually pay attention to is the **access key** `start/` creates: it's a real,
> working credential the moment the script runs, exactly the kind of long-lived secret this whole exercise
> exists to eliminate. Delete it as part of your cleanup even if you don't finish the rest of the exercise.

## Run it

```bash
aws sts get-caller-identity   # confirm you're pointed at the right sandbox account, per init/README.md
cd start && ./setup-legacy-iam-user.sh   # creates the legacy IAM user + access key (the "before" state)

# then open QUESTION.md and work through the exercise in the IAM Identity Center console
```

## Clean up

```bash
USER_NAME="$(cat /tmp/aws-idc-demo-legacy-user)"
ACCESS_KEY_ID="$(cat /tmp/aws-idc-demo-legacy-access-key-id)"

aws iam delete-access-key --user-name "${USER_NAME}" --access-key-id "${ACCESS_KEY_ID}"
aws iam delete-user-policy --user-name "${USER_NAME}" --policy-name legacy-platform-engineer-readonly
aws iam delete-user --user-name "${USER_NAME}"

# Then, in the Identity Center console: delete the account assignment, the permission set, the group,
# and (if you created one for this exercise) the demo user, see ANSWER.md's exact navigation.
```
