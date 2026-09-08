# Answer: Console-Driven Compliance Setup

> [!NOTE]
> AWS periodically reshuffles console screens. The navigation below matches the current AWS Config
> console at the time this was written. If a label or page layout has moved, the underlying concept
> (recorder → delivery channel → rule → remediation) hasn't, use the CLI verification commands in each
> task as the source of truth for whether you actually succeeded, not the exact screen wording.

## Task 1: enable AWS Config

1. Go to **AWS Config** in the console (`https://console.aws.amazon.com/config/`).
2. If this is the first time Config has been set up in this account/region, you land on a **Settings**
   / **Get started** page. Configure:
   - **Resource types to record** → choose "Record all resources supported in this region" and enable
     "Include global resources (e.g., AWS IAM resources)".
   - **Amazon S3 bucket** → "Choose a bucket from your account", and select the delivery bucket printed
     by the bootstrap script (`cat /tmp/aws-config-demo-delivery-bucket-name`).
   - **AWS Config role** → "Choose a role from your account" (do **not** let it create a new
     service-linked role) and select `aws-config-demo-recorder-role`.
   - Leave Amazon SNS topic empty (not needed for this exercise).
3. Save. Config starts recording immediately once the initial setup is confirmed, there's no separate
   "start recording" toggle to hunt for on first-time setup (that toggle only appears later, on the
   Settings page, if you ever stop and need to restart recording).

**Verify:**

```bash
aws configservice describe-configuration-recorder-status
```

Look for `"recording": true` and `"lastStatus": "SUCCESS"`.

## Task 2: add the managed rule

1. In the left navigation, choose **Rules**.
2. Choose **Add rule**.
3. Search the AWS managed rule catalog for `S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED` (the search box
   matches on the rule's identifier or its plain-English name, "S3 bucket level public access
   prohibited").
4. Select it, leave the default trigger type (configuration changes) and no scope restriction (evaluate
   every S3 bucket in the account), and choose **Save**.
5. Config runs an initial evaluation automatically after the rule is added, this can take a minute or
   two.

**Verify:**

```bash
aws configservice describe-compliance-by-config-rule \
  --config-rule-names s3-bucket-level-public-access-prohibited
```

You should see your `northwind-analytics-exports-demo-*` bucket listed with compliance type
`NON_COMPLIANT`.

## Task 3: wire up manual remediation

1. From **Rules**, open the `s3-bucket-level-public-access-prohibited` rule's detail page.
2. Choose **Actions** → **Manage remediation**.
3. Choose **Manual remediation**, then pick `AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock`
   from the recommended remediation actions list.
4. Under **Resource ID parameter**, choose `BucketName`, this is what tells Config to substitute each
   non-compliant resource's actual bucket name at remediation time, instead of a single hardcoded one.
5. For `AutomationAssumeRole`, enter the ARN of `aws-config-demo-remediation-role`
   (`arn:aws:iam::<your-account-id>:role/aws-config-demo-remediation-role`).
6. Leave the other parameters at their defaults (`RestrictPublicBuckets`, `BlockPublicAcls`,
   `BlockPublicPolicy`, `IgnorePublicAcls` all default to `true`, which is exactly what you want).
7. Save, then go back to the rule's list of non-compliant resources and manually trigger the remediation
   action against your bucket (**Actions** on the specific resource row → **Remediate**).

**Verify:**

```bash
aws s3api get-public-access-block --bucket "$(cat /tmp/aws-config-demo-bucket-name)"
curl -s -o /dev/null -w '%{http_code}\n' \
  "https://$(cat /tmp/aws-config-demo-bucket-name).s3.amazonaws.com/exports/sample-export.json"
```

Expect all four public-access-block settings `true`, and the `curl` to return `403`.

**Reasoning answer:** automatic-first risk is exactly `../TUTORIAL.md`'s CAUTION callout, if the
remediation configuration, the target resource ID parameter, or the automation document's own logic is
wrong in a way you haven't caught yet, `Automatic: true` applies that mistake to *every* matching
resource the rule ever flags, at machine speed, with nobody in the loop to catch it before it's already
happened account-wide. Testing manually against one resource first catches a wrong parameter, a
too-broad scope, or an automation document that does something other than what you expected, while the
blast radius is exactly one bucket, not the whole fleet.

## Task 4: flip to automatic, prove self-healing

1. Back on the remediation configuration (**Actions** → **Manage remediation** on the rule), switch from
   **Manual remediation** to **Automatic remediation**.
2. Set **Maximum automatic attempts** to `3` (leave retry window at its default).
3. Save.
4. Re-break the bucket exactly as `QUESTION.md` Task 4 shows (the `put-public-access-block` command
   turning every setting back to `false`).
5. Wait, don't touch the console or CLI again. Config's configuration-change trigger fires once it
   records the new (non-compliant) state, evaluates the rule, and (since remediation is now automatic)
   invokes the SSM Automation document without any further input from you.
6. After a few minutes, re-run the verification command from Task 3.

If the public-access-block settings are back to fully blocked and you didn't touch anything after the
`put-public-access-block` command, you've just watched the exact loop that would have closed the Deep
Root Analytics gap: public exposure → detected → fixed, in minutes, with nobody paged.

## What you actually built

A working instance of the state machine in `../TUTORIAL.md`'s "Remediation, Closing the Loop
Automatically" section: `COMPLIANT → NON_COMPLIANT → Remediating → COMPLIANT`, entirely self-driven once
the automatic remediation configuration was in place. Compare this against the CLI and Terraform
versions of this same exercise (`../cli-driven-compliance-automation/`,
`../terraform-compliance-as-code/`), same end state, three different ways of getting there.
