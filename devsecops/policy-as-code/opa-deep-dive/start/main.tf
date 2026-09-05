# INSECURE — see QUESTION.md Task 1. Two real, common misconfigurations:
# a publicly-readable S3 bucket, and a security group open to the world on
# SSH. Neither has been applied to real AWS yet — this is evaluated purely
# via `terraform plan`, no real cloud resources are created.

terraform {
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
  }
}

provider "aws" {
  region                      = "us-east-1"
  skip_credentials_validation = true
  skip_requesting_account_id  = true
  skip_metadata_api_check     = true
  access_key                  = "fake"
  secret_key                  = "fake"
}

resource "aws_s3_bucket" "order_exports" {
  bucket = "checkout-order-exports"
}

resource "aws_s3_bucket_acl" "order_exports" {
  bucket = aws_s3_bucket.order_exports.id
  acl    = "public-read"
}

resource "aws_security_group" "orders_api" {
  name        = "orders-api-sg"
  description = "Security group for the orders-api service"

  ingress {
    description = "SSH from anywhere"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
}
