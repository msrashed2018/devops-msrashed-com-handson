# Answer: Multi-Account Guardrails, as CloudFormation

Read this only after attempting `QUESTION.md` yourself.

## `complete/template.yaml`

```yaml
AWSTemplateFormatVersion: "2010-09-09"
Description: >-
  AWS Organizations multi-account guardrails: one OU, four Service Control Policies.

Parameters:
  OrganizationRootId:
    Type: String
    Description: >-
      The organization root ID this OU nests under (from `aws organizations list-roots`).
    AllowedPattern: "^r-[0-9a-z]{4,32}$"

Resources:
  WorkloadsOU:
    Type: AWS::Organizations::OrganizationalUnit
    Properties:
      Name: northwind-workloads
      ParentId: !Ref OrganizationRootId

  DenyLeaveOrgPolicy:
    Type: AWS::Organizations::Policy
    Properties:
      Name: northwind-deny-leave-org
      Description: Prevents any principal in this OU from detaching the account from the organization
      Type: SERVICE_CONTROL_POLICY
      TargetIds:
        - !Ref WorkloadsOU
      Content:
        Version: "2012-10-17"
        Statement:
          - Sid: DenyLeaveOrganization
            Effect: Deny
            Action: organizations:LeaveOrganization
            Resource: "*"

  DenyDisableCloudTrailPolicy:
    Type: AWS::Organizations::Policy
    Properties:
      Name: northwind-deny-disable-cloudtrail
      Description: Prevents disabling the organization's audit trail
      Type: SERVICE_CONTROL_POLICY
      TargetIds:
        - !Ref WorkloadsOU
      Content:
        Version: "2012-10-17"
        Statement:
          - Sid: DenyDisableCloudTrail
            Effect: Deny
            Action:
              - cloudtrail:StopLogging
              - cloudtrail:DeleteTrail
              - cloudtrail:UpdateTrail
            Resource: "*"

  RegionRestrictionPolicy:
    Type: AWS::Organizations::Policy
    Properties:
      Name: northwind-region-restriction
      Description: Restricts operations to approved regions, with global-service exceptions
      Type: SERVICE_CONTROL_POLICY
      TargetIds:
        - !Ref WorkloadsOU
      Content:
        Version: "2012-10-17"
        Statement:
          - Sid: DenyOutsideApprovedRegions
            Effect: Deny
            NotAction:
              - iam:*
              - organizations:*
              - route53:*
              - route53domains:*
              - cloudfront:*
              - support:*
              - sts:*
              - budgets:*
              - globalaccelerator:*
              - waf:*
              - shield:*
            Resource: "*"
            Condition:
              StringNotEquals:
                aws:RequestedRegion:
                  - us-east-1
                  - eu-west-1

  RootLockdownPolicy:
    Type: AWS::Organizations::Policy
    Properties:
      Name: northwind-root-lockdown
      Description: Locks down root user actions to the bare minimum
      Type: SERVICE_CONTROL_POLICY
      TargetIds:
        - !Ref WorkloadsOU
      Content:
        Version: "2012-10-17"
        Statement:
          - Sid: DenyMostActionsForRoot
            Effect: Deny
            NotAction:
              - iam:CreateAccountAlias
              - iam:DeleteAccountAlias
              - iam:GetAccountSummary
            Resource: "*"
            Condition:
              StringLike:
                aws:PrincipalArn: "arn:aws:iam::*:root"

Outputs:
  WorkloadsOUId:
    Description: The ID of the northwind-workloads OU
    Value: !Ref WorkloadsOU

  DenyLeaveOrgPolicyId:
    Value: !Ref DenyLeaveOrgPolicy

  DenyDisableCloudTrailPolicyId:
    Value: !Ref DenyDisableCloudTrailPolicy

  RegionRestrictionPolicyId:
    Value: !Ref RegionRestrictionPolicy

  RootLockdownPolicyId:
    Value: !Ref RootLockdownPolicy
```

## Deploy and verify

```bash
ROOT_ID="$(aws organizations list-roots --query "Roots[0].Id" --output text)"

aws cloudformation deploy \
  --template-file complete/template.yaml \
  --stack-name northwind-analytics-org-guardrails \
  --parameter-overrides OrganizationRootId="${ROOT_ID}"

aws cloudformation describe-stacks \
  --stack-name northwind-analytics-org-guardrails \
  --query "Stacks[0].Outputs" --output table

OU_ID="$(aws cloudformation describe-stacks --stack-name northwind-analytics-org-guardrails \
  --query "Stacks[0].Outputs[?OutputKey=='WorkloadsOUId'].OutputValue" --output text)"

aws organizations list-policies-for-target \
  --target-id "${OU_ID}" \
  --filter SERVICE_CONTROL_POLICY \
  --query "Policies[].Name" --output table
```

## Why native YAML `Content` instead of a JSON string

Unlike the CLI example (which necessarily writes `Content` as a JSON string, since that's what the
`organizations` API takes directly), CloudFormation lets you express `Content` as a native YAML mapping, and
CloudFormation converts it to the JSON the Organizations API needs at deploy time. This means the policy
document participates in CloudFormation's own YAML validation and gets consistent indentation-based structure
instead of being an opaque string CloudFormation can't see inside, catching a malformed policy document at
`validate-template` time rather than only at deploy time.

## Clean up

```bash
aws cloudformation delete-stack --stack-name northwind-analytics-org-guardrails
aws cloudformation wait stack-delete-complete --stack-name northwind-analytics-org-guardrails
```

CloudFormation detaches and deletes all four SCPs and removes the OU automatically. It never touches the AWS
Organization itself.
