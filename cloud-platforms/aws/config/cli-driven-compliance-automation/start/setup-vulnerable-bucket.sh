#!/usr/bin/env bash
# Bootstrap for the CLI-driven AWS Config exercise. Unlike the console-driven
# sibling example, this one creates ONLY the deliberately-public data bucket
# — every other step (delivery bucket, IAM roles, recorder, rule,
# remediation) is QUESTION.md's exercise, done entirely with `aws
# configservice` and friends.

set -euo pipefail

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGION="$(aws configure get region)"
SUFFIX="$(date +%s | tail -c 6)"
DATA_BUCKET="northwind-analytics-exports-cli-demo-${SUFFIX}"

echo "Account: ${ACCOUNT_ID}  Region: ${REGION}"
echo "Data bucket (will be made public): ${DATA_BUCKET}"

aws s3api create-bucket \
  --bucket "${DATA_BUCKET}" \
  --region "${REGION}" \
  $( [ "${REGION}" != "us-east-1" ] && echo "--create-bucket-configuration LocationConstraint=${REGION}" )

echo '{"contact_id":"demo-0001","note":"synthetic placeholder record, not real PII"}' \
  > /tmp/sample-export.json
aws s3 cp /tmp/sample-export.json "s3://${DATA_BUCKET}/exports/sample-export.json"

aws s3api put-public-access-block \
  --bucket "${DATA_BUCKET}" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

cat > /tmp/public-read-policy-cli.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Sid": "PublicReadGetObject",
    "Effect": "Allow",
    "Principal": "*",
    "Action": "s3:GetObject",
    "Resource": "arn:aws:s3:::${DATA_BUCKET}/*"
  }]
}
EOF
aws s3api put-bucket-policy --bucket "${DATA_BUCKET}" --policy file:///tmp/public-read-policy-cli.json

echo "${DATA_BUCKET}" > /tmp/aws-config-cli-demo-bucket-name

echo
echo "Done. Data bucket (public): ${DATA_BUCKET}"
echo "Prove it's public: aws s3api get-bucket-policy-status --bucket ${DATA_BUCKET}"
echo "Everything else (delivery bucket, IAM roles, recorder, rule, remediation)"
echo "is QUESTION.md's exercise — nothing else has been created yet."
