# Answer: Multi-Account Guardrails, via the AWS CLI

Read this only after attempting `QUESTION.md` yourself.

## Task 1: Write the four SCP JSON files

```bash
mkdir -p scps && cd scps

cat > deny-leave-org.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyLeaveOrganization",
      "Effect": "Deny",
      "Action": "organizations:LeaveOrganization",
      "Resource": "*"
    }
  ]
}
EOF

cat > deny-disable-cloudtrail.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyDisableCloudTrail",
      "Effect": "Deny",
      "Action": [
        "cloudtrail:StopLogging",
        "cloudtrail:DeleteTrail",
        "cloudtrail:UpdateTrail"
      ],
      "Resource": "*"
    }
  ]
}
EOF

cat > region-restriction.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyOutsideApprovedRegions",
      "Effect": "Deny",
      "NotAction": [
        "iam:*", "organizations:*", "route53:*", "route53domains:*",
        "cloudfront:*", "support:*", "sts:*", "budgets:*",
        "globalaccelerator:*", "waf:*", "shield:*"
      ],
      "Resource": "*",
      "Condition": {
        "StringNotEquals": {
          "aws:RequestedRegion": ["us-east-1", "eu-west-1"]
        }
      }
    }
  ]
}
EOF

cat > root-lockdown.json <<'EOF'
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "DenyMostActionsForRoot",
      "Effect": "Deny",
      "NotAction": [
        "iam:CreateAccountAlias",
        "iam:DeleteAccountAlias",
        "iam:GetAccountSummary"
      ],
      "Resource": "*",
      "Condition": {
        "StringLike": {
          "aws:PrincipalArn": "arn:aws:iam::*:root"
        }
      }
    }
  ]
}
EOF
```

## Task 2 + 3: Create and attach each policy

```bash
OU_ID="$(cat /tmp/aws-org-demo-ou-id)"

declare -A POLICIES=(
  [northwind-deny-leave-org]="deny-leave-org.json|Prevents any principal in this OU from detaching the account from the organization"
  [northwind-deny-disable-cloudtrail]="deny-disable-cloudtrail.json|Prevents disabling the org's audit trail"
  [northwind-region-restriction]="region-restriction.json|Restricts operations to approved regions, with global-service exceptions"
  [northwind-root-lockdown]="root-lockdown.json|Locks down root user actions to the bare minimum"
)

for NAME in "${!POLICIES[@]}"; do
  FILE="${POLICIES[$NAME]%%|*}"
  DESC="${POLICIES[$NAME]#*|}"

  POLICY_ID="$(aws organizations create-policy \
    --name "${NAME}" \
    --description "${DESC}" \
    --type SERVICE_CONTROL_POLICY \
    --content "file://${FILE}" \
    --query "Policy.PolicySummary.Id" --output text)"

  echo "Created ${NAME}: ${POLICY_ID}"

  aws organizations attach-policy --policy-id "${POLICY_ID}" --target-id "${OU_ID}"
  echo "Attached ${NAME} to ${OU_ID}"
done
```

## Task 4: Verify

```bash
aws organizations list-policies-for-target \
  --target-id "${OU_ID}" \
  --filter SERVICE_CONTROL_POLICY \
  --query "Policies[].{Name:Name,Id:Id}" --output table

# Expect FullAWSAccess plus the four northwind-* policies above.

POLICY_ID="$(aws organizations list-policies --filter SERVICE_CONTROL_POLICY \
  --query "Policies[?Name=='northwind-region-restriction'].Id" --output text)"
aws organizations describe-policy --policy-id "${POLICY_ID}" --query "Policy.Content" --output text | python3 -m json.tool
```

## Task 5: Script it end to end

```bash
cat > apply-guardrails.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
TARGET_OU_ID="${1:?usage: apply-guardrails.sh <ou-id>}"

for name_file in \
  "northwind-deny-leave-org:deny-leave-org.json" \
  "northwind-deny-disable-cloudtrail:deny-disable-cloudtrail.json" \
  "northwind-region-restriction:region-restriction.json" \
  "northwind-root-lockdown:root-lockdown.json"; do

  NAME="${name_file%%:*}"
  FILE="${name_file#*:}"

  EXISTING_ID="$(aws organizations list-policies --filter SERVICE_CONTROL_POLICY \
    --query "Policies[?Name=='${NAME}'].Id" --output text)"

  if [ -n "${EXISTING_ID}" ]; then
    POLICY_ID="${EXISTING_ID}"
    aws organizations update-policy --policy-id "${POLICY_ID}" --content "file://${FILE}"
    echo "Updated ${NAME} (${POLICY_ID})"
  else
    POLICY_ID="$(aws organizations create-policy --name "${NAME}" --type SERVICE_CONTROL_POLICY \
      --content "file://${FILE}" --query "Policy.PolicySummary.Id" --output text)"
    echo "Created ${NAME} (${POLICY_ID})"
  fi

  aws organizations attach-policy --policy-id "${POLICY_ID}" --target-id "${TARGET_OU_ID}" 2>/dev/null || true
done
SCRIPT
chmod +x apply-guardrails.sh
```

Re-running `./apply-guardrails.sh <ou-id>` against the same OU (or a second OU) is safe: `update-policy`
handles the already-exists case, and `attach-policy` failing silently when already attached (suppressed with
`|| true`) keeps the script idempotent, the property that makes this genuinely reusable across every OU a
growing organization adds later.
