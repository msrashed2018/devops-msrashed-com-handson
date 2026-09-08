# Exercise: Multi-Account Guardrails, via the AWS CLI

## Scenario

Same scenario as the console-driven sibling example: `start/setup-baseline-org.sh` created (or confirmed) an
AWS Organization and one OU, `northwind-workloads`, with zero custom guardrails. This time, do it entirely
through the `aws organizations` CLI, the way you'd actually script a guardrail rollout across many OUs at
once in a real platform team.

## Tasks

1. Write the four SCP JSON documents to local files (`deny-leave-org.json`, `deny-disable-cloudtrail.json`,
   `region-restriction.json`, `root-lockdown.json`), matching the same four guardrails from the console
   exercise (deny leaving the org, deny disabling CloudTrail, region restriction to your two chosen regions
   with global-service exceptions, root user lockdown).
2. Create each as a service control policy with `aws organizations create-policy`, capturing each policy's
   `Id` from the output.
3. Attach all four to the `northwind-workloads` OU with `aws organizations attach-policy`.
4. Verify with `aws organizations list-policies-for-target` and `aws organizations describe-policy`.
5. **Extra**: write a small shell script that does steps 1-3 for all four policies in one run, so this
   becomes a repeatable operation instead of four sets of manual commands, the actual habit real platform
   teams build before ever reaching for Terraform/CloudFormation (see the `terraform-*` and
   `cloudformation-*` siblings of this example for the next step up from a shell script).

## Acceptance criteria

- [ ] Four SCP JSON files exist locally, each valid IAM policy grammar.
- [ ] `aws organizations list-policies --filter SERVICE_CONTROL_POLICY` shows four new `northwind-*` policies
      alongside the default `FullAWSAccess`.
- [ ] All four are attached to the `northwind-workloads` OU (verify the OU's ID first with
      `aws organizations list-organizational-units-for-parent`).
- [ ] `describe-policy` on each returns exactly the JSON you authored.
- [ ] You can re-run your script against a second, freshly-created OU and get the identical result
      (idempotency is the point of scripting this at all).

Don't read `ANSWER.md` until you've attempted every task.
