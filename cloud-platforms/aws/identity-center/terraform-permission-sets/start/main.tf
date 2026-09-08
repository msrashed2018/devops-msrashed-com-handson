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

# --- The naive "before" state ------------------------------------------------
#
# A legacy IAM user with a real, long-lived access key — the exact pattern
# ../../TUTORIAL.md's "Why This Matters" argues against, expressed as real
# Terraform (so it's clear this isn't a hypothetical: plenty of real
# organizations have exactly this resource in their state files today).

resource "aws_iam_user" "legacy_platform_engineer" {
  name = "northwind-legacy-platform-engineer"
}

resource "aws_iam_user_policy" "legacy_platform_engineer_readonly" {
  name = "legacy-platform-engineer-readonly"
  user = aws_iam_user.legacy_platform_engineer.name

  policy = jsonencode({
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

resource "aws_iam_access_key" "legacy_platform_engineer" {
  user = aws_iam_user.legacy_platform_engineer.name
}

output "legacy_access_key_id" {
  value = aws_iam_access_key.legacy_platform_engineer.id
}
