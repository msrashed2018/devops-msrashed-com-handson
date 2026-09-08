# The naive "before" state: a plain S3 bucket module, made public, with
# ZERO compliance tooling — no AWS Config, no rule, no remediation. This is
# what northwind-analytics' actual Terraform looked like before the 2017
# Deep Root Analytics-shaped exposure would have been caught (see
# ../../TUTORIAL.md's "Why This Matters"). QUESTION.md's exercise is to
# extend this into `complete/` by adding AWS Config as Terraform-managed
# compliance-as-code — the "sin" here isn't the bucket itself, it's that
# nothing is watching it.

terraform {
  required_version = ">= 1.5"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {}

resource "random_id" "suffix" {
  byte_length = 3
}

resource "aws_s3_bucket" "exports" {
  bucket = "northwind-analytics-exports-tf-demo-${random_id.suffix.hex}"
}

resource "aws_s3_bucket_public_access_block" "exports" {
  bucket = aws_s3_bucket.exports.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}

resource "aws_s3_bucket_policy" "public_read" {
  bucket = aws_s3_bucket.exports.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid       = "PublicReadGetObject"
      Effect    = "Allow"
      Principal = "*"
      Action    = "s3:GetObject"
      Resource  = "${aws_s3_bucket.exports.arn}/*"
    }]
  })

  depends_on = [aws_s3_bucket_public_access_block.exports]
}

resource "aws_s3_object" "sample" {
  bucket  = aws_s3_bucket.exports.id
  key     = "exports/sample-export.json"
  content = jsonencode({ contact_id = "demo-0001", note = "synthetic placeholder record, not real PII" })
}

output "bucket_name" {
  value = aws_s3_bucket.exports.id
}
