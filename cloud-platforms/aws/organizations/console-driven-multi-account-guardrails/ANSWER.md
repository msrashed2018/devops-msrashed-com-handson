# Answer: Multi-Account Guardrails, via the AWS Organizations Console

Read this only after attempting `QUESTION.md` yourself.

## Before you start: enable SCPs if this is a fresh organization

A brand-new organization has service control policies available automatically once created with
`--feature-set ALL` (which `start/setup-baseline-org.sh` used). Confirm from the console: **AWS Organizations
console → Policies → Service control policies** should show an "Enabled" status and the default
`FullAWSAccess` policy already listed.

## Task 1: Deny leaving the organization

1. In the AWS Organizations console, go to **Policies → Service control policies → Create policy**.
2. Name: `northwind-deny-leave-org`. Description: "Prevents any principal in this OU from detaching the
   account from the organization."
3. Policy JSON:
   ```json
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
   ```
4. Save, then on the policy's detail page, use the **Targets** tab → **Attach** → select the
   `northwind-workloads` OU.

## Task 2: Deny disabling the audit trail

1. Create policy: `northwind-deny-disable-cloudtrail`.
2. Policy JSON:
   ```json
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
   ```
3. Attach to `northwind-workloads`, same as task 1.

## Task 3: Region restriction

1. Create policy: `northwind-region-restriction`.
2. Policy JSON (adjust the two allowed regions to whichever you prefer):
   ```json
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Sid": "DenyOutsideApprovedRegions",
         "Effect": "Deny",
         "NotAction": [
           "iam:*",
           "organizations:*",
           "route53:*",
           "route53domains:*",
           "cloudfront:*",
           "support:*",
           "sts:*",
           "budgets:*",
           "globalaccelerator:*",
           "waf:*",
           "shield:*"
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
   ```
3. Attach to `northwind-workloads`.

> [!CAUTION]
> Test this one carefully before attaching it anywhere that matters, per `../TUTORIAL.md`'s "Testing SCPs
> Safely Before Rollout" section. The `NotAction` list above is a reasonable starting point, not an exhaustive
> one; some AWS services have additional global or regionless API calls. Attaching an incomplete version of
> this SCP to a real production OU can lock out workflows you didn't anticipate.

## Task 4: Root user lockdown

1. Create policy: `northwind-root-lockdown`.
2. Policy JSON:
   ```json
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
   ```
3. Attach to `northwind-workloads`.

> [!NOTE]
> As of mid-2026, AWS applies a similar account-departure protection automatically to new organizations
> created through the console (see `../TUTORIAL.md`'s Task 1 citation); this exercise still has you author it
> explicitly so you understand exactly what the guardrail does and how to extend it, rather than depending
> solely on a default you didn't write.

## Task 5: Verify

Console: **Policies → Service control policies**, open each of the four policies, confirm the **Targets** tab
lists `northwind-workloads`. Then verify via CLI:

```bash
OU_ID="$(cat /tmp/aws-org-demo-ou-id)"

aws organizations list-policies-for-target \
  --target-id "${OU_ID}" \
  --filter SERVICE_CONTROL_POLICY \
  --query "Policies[].{Name:Name,Id:Id}" --output table
# Expect: FullAWSAccess + your four northwind-* policies

for name in northwind-deny-leave-org northwind-deny-disable-cloudtrail northwind-region-restriction northwind-root-lockdown; do
  POLICY_ID="$(aws organizations list-policies --filter SERVICE_CONTROL_POLICY \
    --query "Policies[?Name=='${name}'].Id" --output text)"
  echo "=== ${name} (${POLICY_ID}) ==="
  aws organizations describe-policy --policy-id "${POLICY_ID}" --query "Policy.Content" --output text | python3 -m json.tool
done
```

Each `describe-policy` call should print back exactly the JSON you authored, confirming the console saved
what you intended rather than a silently mangled version.
