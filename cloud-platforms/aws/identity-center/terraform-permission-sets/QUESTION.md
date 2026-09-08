# Exercise: Centralized Permission Sets, as Terraform

## Scenario

`start/main.tf` creates the legacy IAM user (with a real access key) as real Terraform, the exact resource a
migration project needs to remove. Extend it into `complete/main.tf`: add the IAM-Identity-Center-native
replacement using the `aws_ssoadmin_*` and `aws_identitystore_*` resources, and remove the legacy user
entirely, so `terraform plan` on the finished configuration shows the migration as one reviewable diff.

## Tasks

1. `cd start && terraform init && terraform apply` to create the legacy user baseline.
2. In `complete/main.tf`, use the `aws_ssoadmin_instances` data source to discover your existing Identity
   Center instance ARN and identity store ID (Terraform can't create the instance itself; see `init/main.tf`'s
   comment).
3. Add `aws_identitystore_group` for `PlatformEngineers`.
4. Add `aws_ssoadmin_permission_set` for `PlatformEngineerAccess`, plus an
   `aws_ssoadmin_permission_set_inline_policy` with the same scoped policy as the other practice modes.
5. Add `aws_ssoadmin_account_assignment` wiring the group, the permission set, and the current account
   together (use the `aws_caller_identity` data source for the account ID).
6. **Remove** the `aws_iam_user`/`aws_iam_user_policy`/`aws_iam_access_key` resources from `start/main.tf`
   entirely in `complete/main.tf` (don't just comment them out), so `terraform apply` on `complete/`
   decommissions the legacy user as part of the same change that provisions its replacement.
7. Run `terraform plan` and confirm it shows the legacy IAM resources being destroyed and the Identity Center
   resources being created, in one diff.

## Acceptance criteria

- [ ] `complete/main.tf` passes `terraform fmt -check` and `terraform validate`.
- [ ] `terraform plan` (against `start/`'s existing state) shows 3 resources destroyed (user, inline policy,
      access key) and the new Identity Center resources created.
- [ ] After `apply`, `aws sso-admin list-account-assignments` shows the group assigned with the correct
      permission set.
- [ ] The legacy IAM user no longer exists.
- [ ] `terraform destroy` on `complete/` cleanly removes every Identity Center resource this example created.

Don't read `ANSWER.md` until you've attempted every task.
