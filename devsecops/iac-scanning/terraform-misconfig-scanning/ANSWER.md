# Answer / Walkthrough — IaC Scanning with tfsec and Checkov

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — reading the findings

Expect both tools to report, in their own naming schemes:

- **tfsec**: findings tagged under AWS RDS rules for unencrypted storage and public accessibility, and
  an IAM rule for wildcard actions/resources.
- **Checkov**: `CKV_AWS_*`-prefixed checks covering the same three issues.

**The check IDs your own run reports are the ground truth here, not any specific ID written in this
document** — both tools' rule sets are updated regularly, and the exact numbering can shift between
versions. The point of the exercise is reading a real scanner's actual output and understanding *why*
each finding matters, not memorizing an ID.

## Task 2 — Checkov's graph-based advantage

A single-resource scanner evaluates `aws_db_instance.orders` in isolation — it can check "does this
resource itself set `deletion_protection = true`?" but has no way to reason about *relationships between
resources* the way Checkov's graph model can (its most commonly cited example being an S3 bucket that's
private on its own resource block but still exposed because no account-level public-access-block
resource exists anywhere in the configuration — the vulnerability only exists because of what's
*missing* elsewhere in the graph, not because of anything wrong on the bucket resource itself).

For RDS specifically, a reasonable single-resource-scoped addition demonstrating awareness of this
distinction: `deletion_protection = true` and `backup_retention_period` set to a real value (both
started/left at unsafe defaults in `start/main.tf` — `backup_retention_period = 0` disables automated
backups entirely). Both tfsec and Checkov can flag these as single-resource issues; the genuinely
graph-dependent class of finding (the S3-account-public-access-block example) doesn't apply directly to
this RDS-focused exercise, which is itself worth writing down as your answer — not every real
misconfiguration risk requires the graph-based capability, and recognizing which category a given finding
falls into is part of the skill.

## Task 3 — the fixed resources

```hcl
# complete/main.tf
resource "aws_db_instance" "orders" {
  identifier              = "orders-db"
  engine                  = "postgres"
  engine_version          = "16.3"
  instance_class          = "db.t3.micro"
  allocated_storage       = 20
  db_name                 = "orders"
  username                = "orders_admin"

  # Let AWS manage and rotate the master password via Secrets Manager
  # automatically, rather than sourcing a value from Vault ourselves for
  # this specific credential — this is the newer, provider-native option
  # (manage_master_user_password) and is a better fit here specifically
  # because it's the DATABASE'S OWN master credential (a bootstrap secret
  # AWS itself needs to manage the instance), not an application-level
  # credential a service like checkout-notifier would request — that case
  # is exactly what the vault-dynamic-secrets demo covers instead.
  manage_master_user_password = true

  storage_encrypted       = true
  publicly_accessible     = false
  deletion_protection     = true
  backup_retention_period = 7
  skip_final_snapshot     = false
}

resource "aws_iam_policy" "checkout_service" {
  name        = "checkout-service-policy"
  description = "Permissions for the checkout-service application"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["sqs:ReceiveMessage", "sqs:DeleteMessage"]
        Resource = "arn:aws:sqs:us-east-1:123456789012:order-events"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:GetObject"]
        Resource = "arn:aws:s3:::checkout-app-assets/*"
      }
    ]
  })
}
```

**Why `manage_master_user_password = true` rather than a Vault-sourced password here:** this credential
bootstraps the RDS instance itself — AWS's own Secrets Manager integration exists specifically to manage
this exact lifecycle (creation, storage, rotation) natively, with zero application code involved. A
Vault-issued dynamic credential (as in the `secrets-management/vault-dynamic-secrets` demo) is the right
tool for an *application's own* database user — a role Vault creates on demand for a specific service —
not for the database's own master account, which isn't something an application ever authenticates as
directly.

## Task 4 — a real suppression and CI wiring

```hcl
resource "aws_db_instance" "orders" {
  # checkov:skip=CKV_AWS_157: Multi-AZ deliberately not enabled for this
  # practice/demo resource — this is a static-analysis exercise, no real
  # RDS instance is ever created, and Multi-AZ cost/complexity isn't
  # relevant to what this exercise is teaching. Would NOT skip this in a
  # real production database definition.
  ...
}
```

```yaml
# complete/.github/workflows/iac-scan.yml
name: IaC Scan
on: [push, pull_request]

jobs:
  tfsec:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run tfsec
        uses: aquasecurity/tfsec-action@v1.0.3

  checkov:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
      - name: Run Checkov
        uses: bridgecrewio/checkov-action@v12
        with:
          directory: .
          quiet: true
```

**Why run both tools, not just one:** their rule sets, while overlapping substantially, aren't
identical — different maintainers, different update cadences, and (per Task 2) genuinely different
analysis techniques for some categories of finding. Running both is the same "layer complementary
tools rather than trusting one to catch everything" principle already applied to SAST+DAST+SCA earlier
in this course, just applied to infrastructure code instead of application code.

## See also

[tfsec cheat sheet](https://craftops.msrashed.com/cheatsheets/tfsec) and
[checkov cheat sheet](https://craftops.msrashed.com/cheatsheets/checkov) for full CLI/check references.
