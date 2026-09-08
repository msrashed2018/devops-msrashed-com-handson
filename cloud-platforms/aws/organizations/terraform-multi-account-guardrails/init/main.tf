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
  # Uses the default AWS CLI credential chain (AWS_PROFILE, ~/.aws/credentials, etc.)
  # Region matters less here than for most services — AWS Organizations is a
  # global service — but the provider still needs one configured.
}

# Nothing else yet. AWS Organizations must already exist in this account before
# Terraform can manage it here — see ../start/main.tf's comment for why this
# example uses a data source instead of creating the organization itself.
