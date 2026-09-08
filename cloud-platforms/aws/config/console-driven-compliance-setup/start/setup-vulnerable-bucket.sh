#!/usr/bin/env bash
# Bootstrap for the console-driven AWS Config exercise. This is provisioning,
# not the lesson — QUESTION.md's exercise starts once this has run.
#
# Creates, in the caller's account/region:
#   1. An S3 bucket standing in for northwind-analytics' voter-outreach export
#      bucket, deliberately made public — the exact shape of the 2017 Deep
#      Root Analytics exposure (see ../../TUTORIAL.md's "Why This Matters").
#   2. A second S3 bucket for AWS Config to deliver configuration snapshots to.
#   3. Two least-privilege IAM roles: one for the Config recorder itself, one
#      for the SSM Automation remediation document to assume later.
#
# Nothing here uses the AWS Config API — enabling Config is QUESTION.md's
# exercise, done through the console.

set -euo pipefail

ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGION="$(aws configure get region)"
SUFFIX="$(date +%s | tail -c 6)"

DATA_BUCKET="northwind-analytics-exports-demo-${SUFFIX}"
DELIVERY_BUCKET="aws-config-delivery-demo-${SUFFIX}"

echo "Account: ${ACCOUNT_ID}  Region: ${REGION}"
echo "Data bucket (will be made public): ${DATA_BUCKET}"
echo "Config delivery bucket: ${DELIVERY_BUCKET}"

# --- 1. The deliberately public "data export" bucket ------------------------
aws s3api create-bucket \
  --bucket "${DATA_BUCKET}" \
  --region "${REGION}" \
  $( [ "${REGION}" != "us-east-1" ] && echo "--create-bucket-configuration LocationConstraint=${REGION}" )

echo '{"contact_id":"demo-0001","note":"synthetic placeholder record, not real PII"}' \
  > /tmp/sample-export.json
aws s3 cp /tmp/sample-export.json "s3://${DATA_BUCKET}/exports/sample-export.json"

# Turn OFF the account-default S3 Block Public Access for this one bucket —
# the exact misconfiguration this whole exercise exists to detect and fix.
aws s3api put-public-access-block \
  --bucket "${DATA_BUCKET}" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

cat > /tmp/public-read-policy.json <<EOF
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
aws s3api put-bucket-policy --bucket "${DATA_BUCKET}" --policy file:///tmp/public-read-policy.json

# --- 2. The Config delivery bucket ------------------------------------------
aws s3api create-bucket \
  --bucket "${DELIVERY_BUCKET}" \
  --region "${REGION}" \
  $( [ "${REGION}" != "us-east-1" ] && echo "--create-bucket-configuration LocationConstraint=${REGION}" )

# --- 3. IAM role for the Config recorder ------------------------------------
cat > /tmp/config-trust-policy.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Service": "config.amazonaws.com"},
    "Action": "sts:AssumeRole"
  }]
}
EOF
aws iam create-role \
  --role-name aws-config-demo-recorder-role \
  --assume-role-policy-document file:///tmp/config-trust-policy.json

aws iam attach-role-policy \
  --role-name aws-config-demo-recorder-role \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWS_ConfigRole

cat > /tmp/config-s3-write-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": ["s3:PutObject", "s3:GetBucketAcl"],
    "Resource": [
      "arn:aws:s3:::${DELIVERY_BUCKET}",
      "arn:aws:s3:::${DELIVERY_BUCKET}/*"
    ]
  }]
}
EOF
aws iam put-role-policy \
  --role-name aws-config-demo-recorder-role \
  --policy-name aws-config-demo-recorder-policy \
  --policy-document file:///tmp/config-s3-write-policy.json

# --- 4. IAM role the SSM Automation remediation document will assume --------
cat > /tmp/ssm-trust-policy.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Principal": {"Service": "ssm.amazonaws.com"},
    "Action": "sts:AssumeRole"
  }]
}
EOF
aws iam create-role \
  --role-name aws-config-demo-remediation-role \
  --assume-role-policy-document file:///tmp/ssm-trust-policy.json

cat > /tmp/ssm-remediation-policy.json <<EOF
{
  "Version": "2012-10-17",
  "Statement": [{
    "Effect": "Allow",
    "Action": [
      "s3:GetBucketPublicAccessBlock",
      "s3:PutBucketPublicAccessBlock"
    ],
    "Resource": "arn:aws:s3:::${DATA_BUCKET}"
  }]
}
EOF
aws iam put-role-policy \
  --role-name aws-config-demo-remediation-role \
  --policy-name aws-config-demo-remediation-policy \
  --policy-document file:///tmp/ssm-remediation-policy.json

# Save names for the exercise (QUESTION.md/ANSWER.md reference these) and cleanup
echo "${DATA_BUCKET}" > /tmp/aws-config-demo-bucket-name
echo "${DELIVERY_BUCKET}" > /tmp/aws-config-demo-delivery-bucket-name

echo
echo "Done. IAM role trust policies can take up to ~10 seconds to propagate."
echo "Data bucket (public):     ${DATA_BUCKET}"
echo "Delivery bucket:          ${DELIVERY_BUCKET}"
echo "Recorder role ARN:        arn:aws:iam::${ACCOUNT_ID}:role/aws-config-demo-recorder-role"
echo "Remediation role ARN:     arn:aws:iam::${ACCOUNT_ID}:role/aws-config-demo-remediation-role"
echo
echo "Prove the bucket is actually public before moving on:"
echo "  aws s3api get-bucket-policy-status --bucket ${DATA_BUCKET}"
echo "  curl -s -o /dev/null -w '%{http_code}\n' https://${DATA_BUCKET}.s3.amazonaws.com/exports/sample-export.json"
