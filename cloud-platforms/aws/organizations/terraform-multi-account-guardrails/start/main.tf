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
# The AWS Organization itself is treated as a one-time, largely-manual bootstrap
# (created via `aws organizations create-organization`, the console, or one of
# this service group's other practice-mode examples), not something this
# example's Terraform creates — see ../../TUTORIAL.md's "Accounts, the
# Management Account, and Member Accounts" section for why account/org-level
# operations are handled outside a normal apply/destroy lifecycle in real
# practice. This data source just references whatever organization already
# exists in the caller's account.

data "aws_organizations_organization" "this" {}

# The one OU this pattern manages, with ZERO custom SCPs attached — real
# Terraform, just missing the compliance/guardrail layer QUESTION.md asks you
# to add in complete/main.tf.

resource "aws_organizations_organizational_unit" "workloads" {
  name      = "northwind-workloads"
  parent_id = data.aws_organizations_organization.this.roots[0].id
}

output "workloads_ou_id" {
  value = aws_organizations_organizational_unit.workloads.id
}
