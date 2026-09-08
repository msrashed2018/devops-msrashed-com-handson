# init: empty starting point

Nothing is built yet. Before running `start/setup-legacy-iam-user.sh`, confirm your identity and whether IAM
Identity Center is already enabled:

```bash
aws sts get-caller-identity
aws sso-admin list-instances --query "Instances[0].{InstanceArn:InstanceArn,IdentityStoreId:IdentityStoreId}" --output table
```

- If `list-instances` returns an instance, Identity Center is already enabled; note the `InstanceArn` and
  `IdentityStoreId`, you'll need both throughout this exercise.
- If it returns an empty list and your account is **not** managed by AWS Organizations, enable Identity Center
  yourself: `aws sso-admin create-instance --name northwind-analytics`. (If your account *is* managed by
  Organizations, the organization-wide instance is enabled once, in the management account, typically through
  the console the first time; ask whoever administers your sandbox organization if you're unsure it's already
  on.)
