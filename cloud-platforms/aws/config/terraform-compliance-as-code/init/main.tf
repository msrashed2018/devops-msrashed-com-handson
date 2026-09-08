# Bootstrap only — provider configuration, nothing built yet.
# `start/` adds the naive/vulnerable baseline; `complete/` (built by you,
# per QUESTION.md) adds AWS Config as Terraform-managed compliance-as-code.

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  # Uses your default AWS CLI credentials/profile — see this example's
  # README for the sandbox-account warning before running `terraform apply`.
}
