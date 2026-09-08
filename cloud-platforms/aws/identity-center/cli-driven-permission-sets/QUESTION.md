# Exercise: Centralized Permission Sets, via the AWS CLI

## Scenario

Same scenario as the console-driven sibling: `start/setup-legacy-iam-user.sh` created a legacy IAM user with a
real access key. This time, replace it with the Identity-Center-native equivalent entirely through
`aws sso-admin` and `aws identitystore`, including the explicit re-provisioning step needed after the CLI
creates or changes a permission set (the console handles this automatically; scripted access does not).

## Tasks

1. Get your Identity Center instance ARN and identity store ID with `aws sso-admin list-instances`.
2. Create the `PlatformEngineers` group with `aws identitystore create-group`.
3. Create a user and add them to the group with `aws identitystore create-user` and
   `aws identitystore create-group-membership`.
4. Create the `PlatformEngineerAccess` permission set with `aws sso-admin create-permission-set`, then attach
   its inline policy with `aws sso-admin put-inline-policy-to-permission-set`.
5. Create the account assignment with `aws sso-admin create-account-assignment`.
6. **Explicitly provision** the permission set into your account with
   `aws sso-admin provision-permission-set` (the CLI does not do this automatically the way the console's
   assignment wizard does).
7. Verify the generated IAM role exists, then decommission the legacy IAM user.
8. **Extra**: write a small shell script doing steps 2-6 end to end, so onboarding the next platform engineer
   (or the next team entirely) is one script run instead of eight manual commands.

## Acceptance criteria

- [ ] `aws identitystore list-groups` shows `PlatformEngineers`, with at least one member.
- [ ] `aws sso-admin list-permission-sets` shows `PlatformEngineerAccess`.
- [ ] `aws sso-admin list-account-assignments` shows the group assigned to your account with that permission
      set.
- [ ] The generated `AWSReservedSSO_PlatformEngineerAccess_*` IAM role exists in your account (confirming step
      6's explicit provisioning actually ran).
- [ ] `northwind-legacy-platform-engineer`'s access key, inline policy, and the user itself are all deleted.
- [ ] You can explain why step 6 (explicit provisioning) is necessary here but wasn't in the console exercise.

Don't read `ANSWER.md` until you've attempted every task.
