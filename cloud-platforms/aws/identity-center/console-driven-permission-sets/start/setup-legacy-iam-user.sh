#!/usr/bin/env bash
# Bootstrap for the console-driven IAM Identity Center exercise. This is
# provisioning, not the lesson — QUESTION.md's exercise (building the
# Identity-Center-native replacement) starts once this has run.
#
# Creates, in the caller's account:
#   1. An IAM user, "northwind-legacy-platform-engineer", with a scoped
#      inline policy AND a real access key pair — the deliberately naive,
#      pre-Identity-Center pattern this whole exercise exists to replace
#      (see ../../TUTORIAL.md's "Why This Matters" for the credential-leak
#      statistics behind why this pattern is a real, common risk).
#
# Nothing here uses the sso-admin or identitystore APIs — building the
# Identity Center permission set, group, and account assignment is
# QUESTION.md's exercise, done through the console.

set -euo pipefail

USER_NAME="northwind-legacy-platform-engineer"

aws iam create-user --user-name "${USER_NAME}"

cat > /tmp/legacy-platform-engineer-policy.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "ReadOnlyPlatformAccess",
      "Effect": "Allow",
      "Action": [
        "ec2:Describe*",
        "logs:GetLogEvents",
        "logs:FilterLogEvents",
        "logs:DescribeLogGroups",
        "logs:DescribeLogStreams"
      ],
      "Resource": "*"
    }
  ]
}
EOF
aws iam put-user-policy \
  --user-name "${USER_NAME}" \
  --policy-name legacy-platform-engineer-readonly \
  --policy-document file:///tmp/legacy-platform-engineer-policy.json

ACCESS_KEY_JSON="$(aws iam create-access-key --user-name "${USER_NAME}")"
ACCESS_KEY_ID="$(echo "${ACCESS_KEY_JSON}" | python3 -c 'import json,sys; print(json.load(sys.stdin)["AccessKey"]["AccessKeyId"])')"

echo "${USER_NAME}" > /tmp/aws-idc-demo-legacy-user
echo "${ACCESS_KEY_ID}" > /tmp/aws-idc-demo-legacy-access-key-id

echo
echo "Done. Deliberately naive baseline created:"
echo "  IAM user:        ${USER_NAME}"
echo "  Access key ID:   ${ACCESS_KEY_ID}"
echo "  (secret access key was printed once above by 'aws iam create-access-key' — this is exactly"
echo "   the kind of long-lived secret that ends up leaked in a config file or a Git commit; see"
echo "   ../../TUTORIAL.md's 'Why This Matters' for why that's a real, common, costly mistake)"
echo
echo "This user and its access key are the 'before' state QUESTION.md asks you to replace with an"
echo "IAM Identity Center permission set and account assignment, then decommission entirely."
