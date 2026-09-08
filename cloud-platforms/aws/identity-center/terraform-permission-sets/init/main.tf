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
}

# Nothing else yet. IAM Identity Center must already be enabled in this
# account before Terraform can manage permission sets and assignments here —
# see ../start/main.tf's comment for how this example discovers the existing
# instance instead of creating one.
