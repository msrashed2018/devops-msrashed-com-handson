# Answer: Terraform Compliance as Code

Resource and attribute names below were verified against the current `hashicorp/aws` provider
documentation before writing (see `../TUTORIAL.md`'s Further Reading section for the exact pages), this
is real, current HCL, not a guess from memory. `terraform fmt` confirms it's syntactically valid; run
`terraform validate`/`plan` yourself against your own AWS credentials before `apply`.

## `complete/main.tf`

```hcl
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

data "aws_caller_identity" "current" {}

resource "random_id" "suffix" {
  byte_length = 3
}

# --- The data bucket (same as start/, unchanged) ----------------------------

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

# --- Config delivery bucket ---------------------------------------------------

resource "aws_s3_bucket" "config_delivery" {
  bucket = "aws-config-tf-demo-delivery-${random_id.suffix.hex}"
}

# --- IAM: Config recorder role (least privilege) -----------------------------

data "aws_iam_policy_document" "config_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["config.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "config_recorder" {
  name               = "aws-config-tf-demo-recorder-role"
  assume_role_policy = data.aws_iam_policy_document.config_assume_role.json
}

resource "aws_iam_role_policy_attachment" "config_recorder_managed" {
  role       = aws_iam_role.config_recorder.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

data "aws_iam_policy_document" "config_recorder_s3_write" {
  statement {
    effect    = "Allow"
    actions   = ["s3:PutObject", "s3:GetBucketAcl"]
    resources = [aws_s3_bucket.config_delivery.arn, "${aws_s3_bucket.config_delivery.arn}/*"]
  }
}

resource "aws_iam_role_policy" "config_recorder_s3_write" {
  name   = "aws-config-tf-demo-recorder-policy"
  role   = aws_iam_role.config_recorder.id
  policy = data.aws_iam_policy_document.config_recorder_s3_write.json
}

# --- IAM: SSM Automation remediation role (least privilege) -----------------

data "aws_iam_policy_document" "ssm_assume_role" {
  statement {
    effect  = "Allow"
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ssm.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "remediation" {
  name               = "aws-config-tf-demo-remediation-role"
  assume_role_policy = data.aws_iam_policy_document.ssm_assume_role.json
}

data "aws_iam_policy_document" "remediation_s3_public_access_block" {
  statement {
    effect    = "Allow"
    actions   = ["s3:GetBucketPublicAccessBlock", "s3:PutBucketPublicAccessBlock"]
    resources = [aws_s3_bucket.exports.arn]
  }
}

resource "aws_iam_role_policy" "remediation_s3_public_access_block" {
  name   = "aws-config-tf-demo-remediation-policy"
  role   = aws_iam_role.remediation.id
  policy = data.aws_iam_policy_document.remediation_s3_public_access_block.json
}

# --- AWS Config: recorder, delivery channel, start recording ----------------

resource "aws_config_configuration_recorder" "this" {
  name     = "tf-demo-recorder"
  role_arn = aws_iam_role.config_recorder.arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "this" {
  name           = "tf-demo-channel"
  s3_bucket_name = aws_s3_bucket.config_delivery.bucket

  depends_on = [aws_config_configuration_recorder.this]
}

# Creating a recorder resource does not start it: this status resource is
# Terraform's equivalent of `aws configservice start-configuration-recorder`.
resource "aws_config_configuration_recorder_status" "this" {
  name       = aws_config_configuration_recorder.this.name
  is_enabled = true

  depends_on = [aws_config_delivery_channel.this]
}

# --- Config rule + auto-remediation ------------------------------------------

resource "aws_config_config_rule" "s3_public_access_prohibited" {
  name = "s3-bucket-level-public-access-prohibited-tf-demo"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED"
  }

  depends_on = [aws_config_configuration_recorder.this]
}

resource "aws_config_remediation_configuration" "s3_public_access_prohibited" {
  config_rule_name = aws_config_config_rule.s3_public_access_prohibited.name
  resource_type    = "AWS::S3::Bucket"
  target_type      = "SSM_DOCUMENT"
  target_id        = "AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock"
  target_version   = "1"

  parameter {
    name         = "AutomationAssumeRole"
    static_value = aws_iam_role.remediation.arn
  }
  parameter {
    name           = "BucketName"
    resource_value = "RESOURCE_ID"
  }

  automatic                  = true
  maximum_automatic_attempts = 3
  retry_attempt_seconds      = 60

  execution_controls {
    ssm_controls {
      concurrent_execution_rate_percentage = 10
      error_percentage                     = 50
    }
  }
}

output "bucket_name" {
  value = aws_s3_bucket.exports.id
}

output "config_recorder_role_arn" {
  value = aws_iam_role.config_recorder.arn
}

output "remediation_role_arn" {
  value = aws_iam_role.remediation.arn
}
```

## Task 1 notes: why `automatic = true` from the start here

The console and CLI exercises deliberately roll out remediation manual-first, because a single wrong
click or a mistyped parameter goes live against the account immediately. Terraform's own workflow
already provides an equivalent safety gate: `terraform plan` shows you the exact resource, with the
exact parameters, **before** anything is created, you get to review the automation's configuration in
full before it ever reaches AWS, the same review step a manual-remediation test achieves interactively.
That's a defensible reason to accept `automatic = true` in the reviewed, planned HCL, where it would not
be defensible to accept it as the first console click with no prior review.

## Task 2: apply and verify

```bash
cd complete/
terraform init
terraform plan    # review every resource before creating it
terraform apply

terraform output config_recorder_role_arn
aws configservice describe-configuration-recorder-status \
  --configuration-recorder-names tf-demo-recorder
# Expect: "recording": true

aws s3api put-public-access-block \
  --bucket "$(terraform output -raw bucket_name)" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

sleep 180   # give Config a few minutes to evaluate and remediate

aws s3api get-public-access-block --bucket "$(terraform output -raw bucket_name)"
# Expect all four settings back to true, WITHOUT a terraform apply in between
```

## Task 3: the reasoning answer

`terraform plan`/`apply` is a **point-in-time, human-initiated** check, it only re-asserts the intended
state when someone actually runs it, whether that's on a schedule, in CI, or manually. Between runs, the
live account can drift arbitrarily far from what's in version control, and Terraform has no idea until
the next plan. AWS Config's evaluation, by contrast, is **continuous and event-driven**, it reacts to
the configuration-change event itself, typically within minutes, with no human needing to remember to
run anything. The two aren't substitutes: Terraform is the source of truth for *what the state should
be* and the audit trail of *who changed it, reviewed, in git*; Config is the thing that keeps the *live*
state matching that intent in the gaps between deploys, and catches exactly the kind of out-of-band
change (a console click, an emergency CLI fix, a compromised credential) that Terraform structurally
cannot see until someone runs it again. A mature setup runs both, deliberately, for these two different
guarantees.

## What you actually built

The declarative version of the same detection-and-remediation loop as the console and CLI examples, this time expressed so that the account's compliance posture is itself reviewable, diffable,
version-controlled infrastructure. Compare against `../cloudformation-compliance-as-code/` for the
AWS-native IaC equivalent of the same end state.
