# INSECURE — see QUESTION.md. Real, common misconfigurations: an unencrypted,
# publicly-accessible RDS instance, and an IAM policy with wildcard actions
# and resources. Never applied to real AWS — evaluated purely via
# `terraform plan` / static scanning.

resource "aws_db_instance" "orders" {
  identifier             = "orders-db"
  engine                 = "postgres"
  engine_version         = "16.3"
  instance_class         = "db.t3.micro"
  allocated_storage      = 20
  db_name                = "orders"
  username               = "orders_admin"
  password               = "temporary-password-change-me"
  storage_encrypted      = false
  publicly_accessible    = true
  skip_final_snapshot    = true
  backup_retention_period = 0
}

resource "aws_iam_policy" "checkout_service" {
  name        = "checkout-service-policy"
  description = "Permissions for the checkout-service application"

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = "*"
        Resource = "*"
      }
    ]
  })
}
