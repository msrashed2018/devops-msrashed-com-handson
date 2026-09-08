# Exercise: Centralized Permission Sets, as CloudFormation

## Scenario

`start/template.yaml` creates the legacy IAM user with an access key as native CloudFormation. Extend it into
`complete/template.yaml`: add the IAM-Identity-Center-native replacement using `AWS::IdentityStore::Group`,
`AWS::IdentityStore::User`, `AWS::IdentityStore::GroupMembership`, `AWS::SSO::PermissionSet`, and
`AWS::SSO::Assignment`, and remove the legacy user resources entirely, so deploying `complete/` performs the
full migration in one stack update.

## Tasks

1. Get your Identity Center instance ARN and identity store ID:
   `aws sso-admin list-instances --query "Instances[0]"`.
2. Deploy `start/template.yaml` to create the legacy user baseline.
3. In `complete/template.yaml`, add `Parameters` for `IdentityCenterInstanceArn` and `IdentityStoreId`.
4. Add an `AWS::IdentityStore::Group` for `PlatformEngineers`, an `AWS::IdentityStore::User`, and an
   `AWS::IdentityStore::GroupMembership` connecting them.
5. Add an `AWS::SSO::PermissionSet` for `PlatformEngineerAccess` with the same inline policy as the other
   practice modes.
6. Add an `AWS::SSO::Assignment` wiring the group, the permission set, and the current account (use
   `AWS::AccountId` as a pseudo parameter) together.
7. **Remove** `LegacyPlatformEngineerUser` and `LegacyPlatformEngineerAccessKey` entirely from
   `complete/template.yaml`, so deploying it decommissions the legacy user as part of the same change.
8. Deploy and verify.

## Acceptance criteria

- [ ] `complete/template.yaml` is valid CloudFormation YAML.
- [ ] Deploying it creates the group, user, group membership, permission set, and assignment, and removes the
      legacy IAM user and its access key (since they're no longer in the template).
- [ ] `aws sso-admin list-account-assignments` shows the group assigned with the correct permission set.
- [ ] `aws iam list-users` no longer shows `northwind-legacy-platform-engineer`.
- [ ] `aws cloudformation delete-stack` cleanly removes every resource this stack created.

Don't read `ANSWER.md` until you've attempted every task.
