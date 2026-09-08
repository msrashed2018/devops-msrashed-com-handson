# Answer: Multi-Account Guardrails, as Terraform

Read this only after attempting `QUESTION.md` yourself. Full `complete/main.tf`, using the `for_each` refactor
from task 6 directly (the naive four-resource-pair version is a reasonable first pass, but this is the shape
worth ending on):

```hcl
terraform {
  required_version = ">= 1.5"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {}

data "aws_organizations_organization" "this" {}

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "northwind-workloads"
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

locals {
  guardrails = {
    deny-leave-org = {
      description = "Prevents any principal in this OU from detaching the account from the organization"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid      = "DenyLeaveOrganization"
          Effect   = "Deny"
          Action   = "organizations:LeaveOrganization"
          Resource = "*"
        }]
      })
    }

    deny-disable-cloudtrail = {
      description = "Prevents disabling the organization's audit trail"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "DenyDisableCloudTrail"
          Effect = "Deny"
          Action = [
            "cloudtrail:StopLogging",
            "cloudtrail:DeleteTrail",
            "cloudtrail:UpdateTrail",
          ]
          Resource = "*"
        }]
      })
    }

    region-restriction = {
      description = "Restricts operations to approved regions, with global-service exceptions"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "DenyOutsideApprovedRegions"
          Effect = "Deny"
          NotAction = [
            "iam:*", "organizations:*", "route53:*", "route53domains:*",
            "cloudfront:*", "support:*", "sts:*", "budgets:*",
            "globalaccelerator:*", "waf:*", "shield:*",
          ]
          Resource = "*"
          Condition = {
            StringNotEquals = {
              "aws:RequestedRegion" = ["us-east-1", "eu-west-1"]
            }
          }
        }]
      })
    }

    root-lockdown = {
      description = "Locks down root user actions to the bare minimum"
      content = jsonencode({
        Version = "2012-10-17"
        Statement = [{
          Sid    = "DenyMostActionsForRoot"
          Effect = "Deny"
          NotAction = [
            "iam:CreateAccountAlias",
            "iam:DeleteAccountAlias",
            "iam:GetAccountSummary",
          ]
          Resource = "*"
          Condition = {
            StringLike = {
              "aws:PrincipalArn" = "arn:aws:iam::*:root"
            }
          }
        }]
      })
    }
  }
}

resource "aws_organizations_policy" "guardrail" {
  for_each = local.guardrails

  name        = "northwind-${each.key}"
  description = each.value.description
  type        = "SERVICE_CONTROL_POLICY"
  content     = each.value.content
}

resource "aws_organizations_policy_attachment" "guardrail" {
  for_each = local.guardrails

  policy_id = aws_organizations_policy.guardrail[each.key].id
  target_id = aws_organizations_organizational_unit.workloads.id
}

output "workloads_ou_id" {
  value = aws_organizations_organizational_unit.workloads.id
}

output "attached_guardrails" {
  value = { for k, v in aws_organizations_policy.guardrail : k => v.id }
}
```

## Apply and verify

```bash
cd complete
terraform init
terraform validate
terraform plan   # expect: 1 OU (if not already applied from start/) + 4 policies + 4 attachments

terraform apply

terraform output attached_guardrails

OU_ID="$(terraform output -raw workloads_ou_id)"
aws organizations list-policies-for-target \
  --target-id "${OU_ID}" \
  --filter SERVICE_CONTROL_POLICY \
  --query "Policies[].Name" --output table
```

## Why `for_each` over four repeated resource blocks

The naive first pass (four separate `aws_organizations_policy` resources, four separate
`aws_organizations_policy_attachment` resources, one pair per guardrail) works, but it means adding a fifth
guardrail later is a copy-paste-and-rename exercise, exactly the kind of drift `.claude/rules/
pattern-consistency.md`-style discipline exists to prevent. The `for_each` version makes adding guardrail
number five a single new entry in the `local.guardrails` map: Terraform generates both the policy and its
attachment automatically, and `terraform plan` shows precisely one new policy and one new attachment, nothing
else, which is exactly the small, reviewable diff a real pull request for "add one more org-wide guardrail"
should produce.

## Clean up

```bash
cd complete && terraform destroy
```

`terraform destroy` detaches and deletes all four SCPs and removes the `northwind-workloads` OU. It does not
touch the AWS Organization itself, since this example never created one, only referenced it via data source.
