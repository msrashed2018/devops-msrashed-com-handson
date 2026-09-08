# Exercise: Centralized Permission Sets, via the AWS Console

## Scenario

`start/setup-legacy-iam-user.sh` created `northwind-legacy-platform-engineer`, an IAM user with a scoped
read-only policy and a real access key, standing in for the manual, per-account, long-lived-credential pattern
northwind-analytics has been using for its platform team. Your job: replace it with the IAM-Identity-Center-
native equivalent, entirely through the AWS console, and decommission the legacy user.

## Tasks

1. **Confirm IAM Identity Center is enabled** and note your instance's identity store.
2. **Create a group** named `PlatformEngineers` in the Identity Center directory.
3. **Create a user** (a synthetic placeholder is fine, e.g. `engineer@northwind-analytics.example`) and add
   them to the `PlatformEngineers` group.
4. **Create a permission set** named `PlatformEngineerAccess` with the same effective access as the legacy
   IAM user's inline policy: `ec2:Describe*` and read-only CloudWatch Logs actions. Never use
   `AdministratorAccess` as a shortcut.
5. **Create an account assignment** wiring the `PlatformEngineers` group, the `PlatformEngineerAccess`
   permission set, and your current AWS account together.
6. **Verify** the assignment provisioned a real IAM role in your account (visible in the IAM console as
   `AWSReservedSSO_PlatformEngineerAccess_<hash>`).
7. **Decommission the legacy user**: delete its access key, its inline policy, and the user itself.

## Acceptance criteria

- [ ] A `PlatformEngineers` group exists with at least one member.
- [ ] A `PlatformEngineerAccess` permission set exists, scoped to exactly the two categories of read-only
      access the legacy user had, nothing broader.
- [ ] An account assignment exists connecting the group, the permission set, and your account.
- [ ] `aws iam list-roles --query "Roles[?starts_with(RoleName, 'AWSReservedSSO_PlatformEngineerAccess')]"`
      shows the generated role.
- [ ] `northwind-legacy-platform-engineer`'s access key, inline policy, and the user itself are all deleted.
- [ ] You can explain, in one sentence, why the new pattern is materially safer even though it grants the
      same effective permissions.

Don't read `ANSWER.md` until you've attempted every task.
