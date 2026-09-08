# Answer: Centralized Permission Sets, as CloudFormation

Read this only after attempting `QUESTION.md` yourself.

## `complete/template.yaml`

```yaml
AWSTemplateFormatVersion: "2010-09-09"
Description: >-
  IAM Identity Center permission sets: PlatformEngineers group, permission set, and account assignment.

Parameters:
  IdentityCenterInstanceArn:
    Type: String
    Description: >-
      Your IAM Identity Center instance ARN (from `aws sso-admin list-instances`).

  IdentityStoreId:
    Type: String
    Description: >-
      Your identity store ID (from `aws sso-admin list-instances`).

Resources:
  PlatformEngineersGroup:
    Type: AWS::IdentityStore::Group
    Properties:
      IdentityStoreId: !Ref IdentityStoreId
      DisplayName: PlatformEngineers
      Description: northwind-analytics platform engineering team

  PlatformEngineerUser:
    Type: AWS::IdentityStore::User
    Properties:
      IdentityStoreId: !Ref IdentityStoreId
      UserName: engineer
      DisplayName: Northwind Platform Engineer
      Name:
        GivenName: Platform
        FamilyName: Engineer
      Emails:
        - Value: engineer@northwind-analytics.example
          Primary: true

  PlatformEngineerGroupMembership:
    Type: AWS::IdentityStore::GroupMembership
    Properties:
      IdentityStoreId: !Ref IdentityStoreId
      GroupId: !GetAtt PlatformEngineersGroup.GroupId
      MemberId:
        UserId: !GetAtt PlatformEngineerUser.UserId

  PlatformEngineerAccessPermissionSet:
    Type: AWS::SSO::PermissionSet
    Properties:
      Name: PlatformEngineerAccess
      Description: Read-only EC2 and CloudWatch Logs access for platform engineers
      InstanceArn: !Ref IdentityCenterInstanceArn
      SessionDuration: PT1H
      InlinePolicy:
        Version: "2012-10-17"
        Statement:
          - Sid: ReadOnlyPlatformAccess
            Effect: Allow
            Action:
              - ec2:Describe*
              - logs:GetLogEvents
              - logs:FilterLogEvents
              - logs:DescribeLogGroups
              - logs:DescribeLogStreams
            Resource: "*"

  PlatformEngineersAssignment:
    Type: AWS::SSO::Assignment
    Properties:
      InstanceArn: !Ref IdentityCenterInstanceArn
      PermissionSetArn: !GetAtt PlatformEngineerAccessPermissionSet.PermissionSetArn
      PrincipalId: !GetAtt PlatformEngineersGroup.GroupId
      PrincipalType: GROUP
      TargetId: !Ref AWS::AccountId
      TargetType: AWS_ACCOUNT

# LegacyPlatformEngineerUser and LegacyPlatformEngineerAccessKey from
# start/template.yaml are deliberately ABSENT here: removing them from the
# template is what makes deploying this stack decommission the legacy user
# as part of the same change that provisions its replacement.

Outputs:
  PermissionSetArn:
    Value: !GetAtt PlatformEngineerAccessPermissionSet.PermissionSetArn
```

## Deploy and verify

```bash
INSTANCE_ARN="$(aws sso-admin list-instances --query "Instances[0].InstanceArn" --output text)"
IDENTITY_STORE_ID="$(aws sso-admin list-instances --query "Instances[0].IdentityStoreId" --output text)"

aws cloudformation deploy \
  --template-file complete/template.yaml \
  --stack-name northwind-analytics-identity-center-migration \
  --parameter-overrides \
    IdentityCenterInstanceArn="${INSTANCE_ARN}" \
    IdentityStoreId="${IDENTITY_STORE_ID}"

PS_ARN="$(aws cloudformation describe-stacks \
  --stack-name northwind-analytics-identity-center-migration \
  --query "Stacks[0].Outputs[?OutputKey=='PermissionSetArn'].OutputValue" --output text)"

aws sso-admin list-account-assignments \
  --instance-arn "${INSTANCE_ARN}" \
  --account-id "$(aws sts get-caller-identity --query Account --output text)" \
  --permission-set-arn "${PS_ARN}" --output table

aws iam list-users --query "Users[?UserName=='northwind-legacy-platform-engineer']"
# Expect: empty, once you've also deleted the start/ stack (see Clean up)
```

> [!NOTE]
> If you deployed `start/template.yaml` as a **separate** stack (as this example's `README.md` "Run it"
> section does), the legacy user lives in that stack, not this one; deploying `complete/` provisions the
> replacement but doesn't remove the legacy stack's resources on its own. Delete the `start/` stack explicitly
> as part of finishing the migration, per "Clean up" below. If instead you deployed `start/` and then updated
> the *same* stack to `complete/` (a single evolving stack, closer to how the Terraform example works), the
> legacy resources are removed automatically as part of that stack update, since they're no longer in the
> template.

## Clean up

```bash
aws cloudformation delete-stack --stack-name northwind-analytics-identity-center-migration
aws cloudformation delete-stack --stack-name northwind-analytics-identity-center-legacy-baseline
```

CloudFormation removes the group, user, group membership, permission set, and account assignment from the
first stack, and the legacy IAM user and its access key from the second. It never touches the IAM Identity
Center instance itself.
