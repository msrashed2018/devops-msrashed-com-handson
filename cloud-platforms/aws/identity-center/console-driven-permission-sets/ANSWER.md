# Answer: Centralized Permission Sets, via the AWS Console

Read this only after attempting `QUESTION.md` yourself.

## Task 1: Confirm Identity Center is enabled

Console: **IAM Identity Center → Dashboard**. If it shows "Enabled," note the **AWS access portal URL**
(you'll use it later to sign in as the group member you create). If it isn't enabled and your account isn't
part of an AWS Organization, click **Enable**.

## Task 2: Create the `PlatformEngineers` group

1. **IAM Identity Center → Users and groups → Groups tab → Create group**.
2. Group name: `PlatformEngineers`. Description: "northwind-analytics platform engineering team."
3. Create.

## Task 3: Create a user and add them to the group

1. **Users and groups → Users tab → Add user**.
2. Username: `engineer` (or your own name). Email: a synthetic placeholder like
   `engineer@northwind-analytics.example` is fine for this exercise.
3. On the group-membership step of the wizard, add the user to `PlatformEngineers`.

## Task 4: Create the `PlatformEngineerAccess` permission set

1. **Multi-account permissions → Permission sets → Create permission set**.
2. Choose **Custom permission set**.
3. Name: `PlatformEngineerAccess`.
4. Under **Inline policy**, paste:
   ```json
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
   ```
5. Leave session duration at its default (1 hour) unless you have a specific reason to extend it; see
   `../TUTORIAL.md`'s "Session Management and MFA" warning on why longer isn't automatically better.
6. Create.

## Task 5: Create the account assignment

1. **Multi-account permissions → AWS accounts**, check the box next to your current account.
2. **Assign users or groups**.
3. On the **Groups** tab, select `PlatformEngineers`.
4. On the next page, select the `PlatformEngineerAccess` permission set.
5. Submit. IAM Identity Center provisions the generated IAM role in your account automatically as part of
   this step; no separate "provision" click is needed when the assignment is created through the console (the
   CLI/Terraform/CloudFormation siblings of this example show where an explicit provisioning step becomes
   necessary instead).

## Task 6: Verify the generated role

```bash
aws iam list-roles \
  --query "Roles[?starts_with(RoleName, 'AWSReservedSSO_PlatformEngineerAccess')].{Name:RoleName,Arn:Arn}" \
  --output table
```

You should see one role, with a trust policy that allows Identity Center's SAML provider to assume it.

## Task 7: Decommission the legacy IAM user

```bash
USER_NAME="$(cat /tmp/aws-idc-demo-legacy-user)"
ACCESS_KEY_ID="$(cat /tmp/aws-idc-demo-legacy-access-key-id)"

aws iam delete-access-key --user-name "${USER_NAME}" --access-key-id "${ACCESS_KEY_ID}"
aws iam delete-user-policy --user-name "${USER_NAME}" --policy-name legacy-platform-engineer-readonly
aws iam delete-user --user-name "${USER_NAME}"
```

> [!TIP]
> **Why the new pattern is materially safer even with identical effective permissions**: the legacy IAM
> user's access key is a long-lived secret that has to be stored somewhere and stays valid until someone
> notices and rotates it. Signing in through Identity Center never produces a long-lived secret at all; every
> credential it issues expires automatically per the permission set's session duration, so a leak has a small,
> bounded blast radius instead of an open-ended one. See `../TUTORIAL.md`'s "Why This Matters" for the
> statistics behind why this distinction is not theoretical.
