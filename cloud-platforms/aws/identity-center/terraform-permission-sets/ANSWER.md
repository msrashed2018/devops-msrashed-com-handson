# Answer: Centralized Permission Sets, as Terraform

Read this only after attempting `QUESTION.md` yourself. Full `complete/main.tf`:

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

data "aws_ssoadmin_instances" "this" {}
data "aws_caller_identity" "current" {}

locals {
  sso_instance_arn  = tolist(data.aws_ssoadmin_instances.this.arns)[0]
  identity_store_id = tolist(data.aws_ssoadmin_instances.this.identity_store_ids)[0]
}

resource "aws_identitystore_group" "platform_engineers" {
  identity_store_id = local.identity_store_id
  display_name      = "PlatformEngineers"
  description       = "northwind-analytics platform engineering team"
}

resource "aws_identitystore_user" "engineer" {
  identity_store_id = local.identity_store_id
  display_name      = "Northwind Platform Engineer"
  user_name         = "engineer"

  name {
    given_name  = "Platform"
    family_name = "Engineer"
  }

  emails {
    value   = "engineer@northwind-analytics.example"
    primary = true
  }
}

resource "aws_identitystore_group_membership" "engineer_in_platform_engineers" {
  identity_store_id = local.identity_store_id
  group_id          = aws_identitystore_group.platform_engineers.group_id
  member_id         = aws_identitystore_user.engineer.user_id
}

resource "aws_ssoadmin_permission_set" "platform_engineer_access" {
  name             = "PlatformEngineerAccess"
  description      = "Read-only EC2 and CloudWatch Logs access for platform engineers"
  instance_arn     = local.sso_instance_arn
  session_duration = "PT1H"
}

resource "aws_ssoadmin_permission_set_inline_policy" "platform_engineer_access" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.platform_engineer_access.arn

  inline_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ReadOnlyPlatformAccess"
      Effect = "Allow"
      Action = [
        "ec2:Describe*",
        "logs:GetLogEvents",
        "logs:FilterLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams",
      ]
      Resource = "*"
    }]
  })
}

resource "aws_ssoadmin_account_assignment" "platform_engineers_this_account" {
  instance_arn       = local.sso_instance_arn
  permission_set_arn = aws_ssoadmin_permission_set.platform_engineer_access.arn

  principal_id   = aws_identitystore_group.platform_engineers.group_id
  principal_type = "GROUP"

  target_id   = data.aws_caller_identity.current.account_id
  target_type = "AWS_ACCOUNT"
}

# The legacy IAM user, its inline policy, and its access key from start/main.tf
# are deliberately ABSENT here: this is the "remove the old pattern" half of
# the migration, not just an addition. Compare this file to ../start/main.tf
# and notice what's missing, not only what's new.

output "workloads_assignment_permission_set_arn" {
  value = aws_ssoadmin_permission_set.platform_engineer_access.arn
}
```

## Apply and verify

```bash
cd complete
terraform init
terraform validate
terraform plan   # against start/'s existing state: destroys the legacy IAM user, creates the Identity Center resources

terraform apply

aws sso-admin list-account-assignments \
  --instance-arn "$(terraform output -raw workloads_assignment_permission_set_arn | cut -d/ -f1-2)" \
  --account-id "$(aws sts get-caller-identity --query Account --output text)" \
  --permission-set-arn "$(terraform output -raw workloads_assignment_permission_set_arn)" \
  --output table

aws iam list-users --query "Users[?UserName=='northwind-legacy-platform-engineer']"
# Expect: empty, terraform apply already destroyed it
```

## Why this reads as one migration, not two separate changes

Deleting the `aws_iam_user`/`aws_iam_user_policy`/`aws_iam_access_key` blocks from `start/main.tf` (rather
than, say, leaving them in place alongside the new resources) means `terraform plan` on `complete/` shows the
whole migration, decommission and replacement, as a single, reviewable diff: 3 resources destroyed, 6 created.
A reviewer sees exactly the tradeoff being made in one pull request, instead of a first PR that only adds the
new pattern (leaving the risky legacy user running indefinitely "for now") and a second PR, easy to forget,
that finally removes it.

## Clean up

```bash
cd complete/   # or start/, if you haven't built complete/ yet
terraform destroy
```

`terraform destroy` on `complete/` removes every Identity Center resource this example created (the group,
user, permission set, inline policy, and account assignment). It never touches the IAM Identity Center
instance itself, since this example only referenced an already-existing one via data source.
