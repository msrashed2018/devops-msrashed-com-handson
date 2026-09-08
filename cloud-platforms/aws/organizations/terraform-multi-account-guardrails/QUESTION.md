# Exercise: Multi-Account Guardrails, as Terraform

## Scenario

`start/main.tf` references your account's existing AWS Organization (via a data source, not by creating one;
see that file's comment for why) and manages one OU, `northwind-workloads`, with zero custom SCPs. Extend it
into `complete/main.tf`: express the same four guardrails from the console/CLI siblings of this example
(deny leaving the org, deny disabling CloudTrail, region restriction, root user lockdown) as version-controlled
Terraform resources, so this becomes a reviewable pull request instead of four sets of manual commands someone
has to remember to repeat consistently across every OU.

## Tasks

1. `cd start && terraform init && terraform apply` to create the baseline OU.
2. In `complete/main.tf`, add four `aws_organizations_policy` resources, one per guardrail, using
   Terraform's `jsonencode()` (or `heredoc` `<<-EOT` HCL) rather than hand-typed JSON strings, so the policy
   content is itself type-checked HCL.
3. Add four `aws_organizations_policy_attachment` resources, each attaching one policy to the
   `northwind-workloads` OU.
4. Run `terraform plan` and confirm it shows exactly 8 resources to add (4 policies + 4 attachments) and 0
   changes to the existing OU.
5. `terraform apply`, then verify with the AWS CLI that all four SCPs are attached.
6. **Extra**: refactor the four near-identical `aws_organizations_policy`/`aws_organizations_policy_attachment`
   pairs into a `for_each` over a local map of guardrail name → policy document, so adding a fifth guardrail
   later is one new map entry instead of two new resource blocks.

## Acceptance criteria

- [ ] `complete/main.tf` passes `terraform fmt -check` and `terraform validate`.
- [ ] `terraform plan` against a clean state shows the OU plus all 8 SCP resources with no unexpected diffs.
- [ ] After `apply`, `aws organizations list-policies-for-target --target-id <ou-id> --filter SERVICE_CONTROL_POLICY`
      shows all four `northwind-*` policies attached.
- [ ] Every policy document is expressed as HCL (`jsonencode()` or heredoc), not a separate hand-maintained
      `.json` file the Terraform config merely references.
- [ ] `terraform destroy` cleanly removes everything this example created, and only what this example created.

Don't read `ANSWER.md` until you've attempted every task.
