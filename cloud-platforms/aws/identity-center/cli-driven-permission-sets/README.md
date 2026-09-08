# IAM Identity Center: CLI-Driven Permission Sets

**What you'll learn:** replacing a long-lived-access-key IAM user with a centrally managed permission set and
account assignment, entirely through the `aws sso-admin` and `aws identitystore` CLI, including the explicit
provisioning step the console handles automatically but a script must call itself.

**Prerequisites:** a sandbox AWS account, AWS CLI v2 configured with `sso:*` and `identitystore:*`
permissions.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)
**Concept reference:** [`../TUTORIAL.md`](../TUTORIAL.md) (read this first if you haven't already).

This is a **guided-practice example**: see `QUESTION.md` for the exercise and `ANSWER.md` for the full
reference CLI command sequence. Do the exercise yourself before reading the answer.

## Repository structure

```
init/          bootstrap only: confirms your AWS CLI identity and whether IAM Identity Center is already
               enabled, nothing else exists yet
start/         a bootstrap script that creates a legacy IAM user with a real access key, the deliberately
               naive "before" state
QUESTION.md    the exercise: build the Identity-Center-native replacement and decommission the legacy user,
               entirely via the AWS CLI
ANSWER.md      full reference CLI command sequence; read after attempting, not before
complete/      YOU build this (there's nothing to "build" as files here: document what you ran in your own
               notes, e.g. a shell script)
```

## Run it

```bash
aws sts get-caller-identity   # confirm you're pointed at the right sandbox account, per init/README.md
cd start && ./setup-legacy-iam-user.sh   # creates the legacy IAM user + access key (the "before" state)

# then open QUESTION.md and work through the exercise with `aws sso-admin` / `aws identitystore` commands
```

## Clean up

```bash
USER_NAME="$(cat /tmp/aws-idc-demo-legacy-user)"
ACCESS_KEY_ID="$(cat /tmp/aws-idc-demo-legacy-access-key-id)"

aws iam delete-access-key --user-name "${USER_NAME}" --access-key-id "${ACCESS_KEY_ID}"
aws iam delete-user-policy --user-name "${USER_NAME}" --policy-name legacy-platform-engineer-readonly
aws iam delete-user --user-name "${USER_NAME}"

# See ANSWER.md's own "Clean up" section for deleting the Identity Center assignment, permission set,
# group, and demo user via the CLI.
```
