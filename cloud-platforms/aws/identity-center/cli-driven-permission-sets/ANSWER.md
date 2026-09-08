# Answer: Centralized Permission Sets, via the AWS CLI

Read this only after attempting `QUESTION.md` yourself.

## Task 1: Get your instance ARN and identity store ID

```bash
INSTANCE_ARN="$(aws sso-admin list-instances --query "Instances[0].InstanceArn" --output text)"
IDENTITY_STORE_ID="$(aws sso-admin list-instances --query "Instances[0].IdentityStoreId" --output text)"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

echo "Instance ARN: ${INSTANCE_ARN}"
echo "Identity store: ${IDENTITY_STORE_ID}"
```

## Task 2: Create the `PlatformEngineers` group

```bash
GROUP_ID="$(aws identitystore create-group \
  --identity-store-id "${IDENTITY_STORE_ID}" \
  --display-name "PlatformEngineers" \
  --description "northwind-analytics platform engineering team" \
  --query "GroupId" --output text)"

echo "Group: ${GROUP_ID}"
```

## Task 3: Create a user and add them to the group

```bash
USER_ID="$(aws identitystore create-user \
  --identity-store-id "${IDENTITY_STORE_ID}" \
  --user-name "engineer" \
  --display-name "Northwind Platform Engineer" \
  --name '{"GivenName":"Platform","FamilyName":"Engineer"}' \
  --emails '[{"Value":"engineer@northwind-analytics.example","Primary":true}]' \
  --query "UserId" --output text)"

aws identitystore create-group-membership \
  --identity-store-id "${IDENTITY_STORE_ID}" \
  --group-id "${GROUP_ID}" \
  --member-id "UserId=${USER_ID}"

echo "User: ${USER_ID}, added to group ${GROUP_ID}"
```

## Task 4: Create the permission set and attach its inline policy

```bash
PERMISSION_SET_ARN="$(aws sso-admin create-permission-set \
  --instance-arn "${INSTANCE_ARN}" \
  --name "PlatformEngineerAccess" \
  --description "Read-only EC2 and CloudWatch Logs access for platform engineers" \
  --session-duration "PT1H" \
  --query "PermissionSet.PermissionSetArn" --output text)"

cat > /tmp/platform-engineer-inline-policy.json <<'EOF'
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

aws sso-admin put-inline-policy-to-permission-set \
  --instance-arn "${INSTANCE_ARN}" \
  --permission-set-arn "${PERMISSION_SET_ARN}" \
  --inline-policy "file:///tmp/platform-engineer-inline-policy.json"

echo "Permission set: ${PERMISSION_SET_ARN}"
```

## Task 5: Create the account assignment

```bash
aws sso-admin create-account-assignment \
  --instance-arn "${INSTANCE_ARN}" \
  --target-id "${ACCOUNT_ID}" \
  --target-type AWS_ACCOUNT \
  --permission-set-arn "${PERMISSION_SET_ARN}" \
  --principal-type GROUP \
  --principal-id "${GROUP_ID}"
```

`create-account-assignment` itself starts provisioning the generated IAM role for this specific
account/permission-set pair, so for a brand-new assignment task 6's explicit provisioning call is mostly
belt-and-suspenders. It becomes strictly necessary the moment you **update** an existing permission set's
policy after it's already assigned somewhere, which is exactly what task 6 demonstrates.

## Task 6: Explicitly (re-)provision the permission set

```bash
aws sso-admin provision-permission-set \
  --instance-arn "${INSTANCE_ARN}" \
  --permission-set-arn "${PERMISSION_SET_ARN}" \
  --target-id "${ACCOUNT_ID}" \
  --target-type AWS_ACCOUNT
```

## Task 7: Verify, then decommission the legacy user

```bash
aws sso-admin list-account-assignments \
  --instance-arn "${INSTANCE_ARN}" \
  --account-id "${ACCOUNT_ID}" \
  --permission-set-arn "${PERMISSION_SET_ARN}" \
  --output table

aws iam list-roles \
  --query "Roles[?starts_with(RoleName, 'AWSReservedSSO_PlatformEngineerAccess')].RoleName" --output table

USER_NAME="$(cat /tmp/aws-idc-demo-legacy-user)"
ACCESS_KEY_ID="$(cat /tmp/aws-idc-demo-legacy-access-key-id)"
aws iam delete-access-key --user-name "${USER_NAME}" --access-key-id "${ACCESS_KEY_ID}"
aws iam delete-user-policy --user-name "${USER_NAME}" --policy-name legacy-platform-engineer-readonly
aws iam delete-user --user-name "${USER_NAME}"
```

## Task 8: Script it end to end

```bash
cat > migrate-to-identity-center.sh <<'SCRIPT'
#!/usr/bin/env bash
set -euo pipefail

INSTANCE_ARN="$(aws sso-admin list-instances --query "Instances[0].InstanceArn" --output text)"
IDENTITY_STORE_ID="$(aws sso-admin list-instances --query "Instances[0].IdentityStoreId" --output text)"
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"

GROUP_ID="$(aws identitystore list-groups --identity-store-id "${IDENTITY_STORE_ID}" \
  --filters "AttributePath=DisplayName,AttributeValue=PlatformEngineers" \
  --query "Groups[0].GroupId" --output text)"
if [ "${GROUP_ID}" = "None" ]; then
  GROUP_ID="$(aws identitystore create-group --identity-store-id "${IDENTITY_STORE_ID}" \
    --display-name "PlatformEngineers" --description "northwind-analytics platform engineering team" \
    --query "GroupId" --output text)"
fi

PS_ARN="$(aws sso-admin list-permission-sets --instance-arn "${INSTANCE_ARN}" --query "PermissionSets" --output text | \
  xargs -n1 -I{} aws sso-admin describe-permission-set --instance-arn "${INSTANCE_ARN}" --permission-set-arn {} \
  --query "PermissionSet.[Name,PermissionSetArn]" --output text | awk '$1=="PlatformEngineerAccess"{print $2}')"
if [ -z "${PS_ARN}" ]; then
  PS_ARN="$(aws sso-admin create-permission-set --instance-arn "${INSTANCE_ARN}" \
    --name "PlatformEngineerAccess" --session-duration "PT1H" \
    --query "PermissionSet.PermissionSetArn" --output text)"
fi

aws sso-admin put-inline-policy-to-permission-set --instance-arn "${INSTANCE_ARN}" \
  --permission-set-arn "${PS_ARN}" --inline-policy "file:///tmp/platform-engineer-inline-policy.json"

aws sso-admin create-account-assignment --instance-arn "${INSTANCE_ARN}" \
  --target-id "${ACCOUNT_ID}" --target-type AWS_ACCOUNT \
  --permission-set-arn "${PS_ARN}" --principal-type GROUP --principal-id "${GROUP_ID}" 2>/dev/null || true

aws sso-admin provision-permission-set --instance-arn "${INSTANCE_ARN}" \
  --permission-set-arn "${PS_ARN}" --target-id "${ACCOUNT_ID}" --target-type AWS_ACCOUNT

echo "Done. Group: ${GROUP_ID}  Permission set: ${PS_ARN}"
SCRIPT
chmod +x migrate-to-identity-center.sh
```

Re-running this script is safe: it looks up the existing group and permission set by name instead of
recreating them, and `provision-permission-set` at the end is exactly the step that makes a policy edit
(re-running with a changed inline policy file) actually take effect in the account, closing the "I updated the
permission set but nothing changed" trap `../TUTORIAL.md`'s "Provisioning and Reprovisioning in Practice"
section warns about.
