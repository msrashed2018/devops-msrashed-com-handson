# Exercise: Console-Driven Compliance Setup

**Covers:** [AWS Config, Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
and [`../TUTORIAL.md`](../TUTORIAL.md), read the tutorial first if you haven't.

Do this yourself, in the AWS Console, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

You're the platform engineer at `northwind-analytics`, a small data firm. `start/setup-vulnerable-bucket.sh`
just created a bucket standing in for the firm's voter-outreach export data, deliberately made public,
the exact shape of the [2017 Deep Root Analytics exposure](https://www.upguard.com/breaches/the-rnc-files)
(198 million voter records, exposed for a week before anyone noticed). Your job: make sure that never
happens silently again, by making AWS Config both detect and automatically fix it.

Before touching the console, confirm the bucket really is public:

```bash
aws s3api get-bucket-policy-status --bucket "$(cat /tmp/aws-config-demo-bucket-name)"
```

You should see `"PolicyStatus": {"IsPublic": true}`.

## Task 1: enable AWS Config

In the AWS Console, navigate to **AWS Config**. Enable recording using:

- The **existing** IAM role `aws-config-demo-recorder-role` created by the bootstrap script (do not let
  the console create a new default role, the exercise is to use the least-privilege role already
  provisioned for you).
- Record **all resource types**, including global resources.
- Deliver configuration snapshots to the **existing** bucket named in
  `/tmp/aws-config-demo-delivery-bucket-name`.

**Verify:**

```bash
aws configservice describe-configuration-recorder-status
# Expect: "recording": true
```

## Task 2: add the managed rule

Add the AWS managed Config rule that checks bucket-level S3 public access:
`S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED`. Leave it unscoped (evaluate every S3 bucket in the account).

**Verify:**

```bash
aws configservice describe-compliance-by-config-rule \
  --config-rule-names s3-bucket-level-public-access-prohibited
```

Give it a minute or two after adding the rule, then confirm your data bucket shows up as
`NON_COMPLIANT`.

## Task 3: wire up remediation, manual first

From the rule's detail page in the console, configure a remediation action targeting
`AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock`. Use:

- `AutomationAssumeRole` = the ARN of `aws-config-demo-remediation-role`.
- `BucketName` = the **resource ID** (dynamic, not a hardcoded bucket name; this is what lets the same
  remediation fix whichever bucket the rule flags).
- **Manual** remediation for now, do not enable automatic yet.

Trigger the remediation manually against your non-compliant bucket from the console, then confirm it
actually worked:

```bash
aws s3api get-public-access-block --bucket "$(cat /tmp/aws-config-demo-bucket-name)"
# Expect all four settings (BlockPublicAcls, IgnorePublicAcls,
# BlockPublicPolicy, RestrictPublicBuckets) to be true

curl -s -o /dev/null -w '%{http_code}\n' \
  "https://$(cat /tmp/aws-config-demo-bucket-name).s3.amazonaws.com/exports/sample-export.json"
# Expect 403, not 200
```

**Reasoning question (answer before moving on):** why does `../TUTORIAL.md`'s remediation section insist
on testing manually before enabling automatic remediation? What's the actual failure mode automatic-first
risks?

## Task 4: flip to automatic, and prove it actually self-heals

Edit the remediation configuration to set it **automatic**, with `MaximumAutomaticAttempts` = 3. Then
deliberately re-break the bucket to prove the loop closes without you touching it again:

```bash
aws s3api put-public-access-block \
  --bucket "$(cat /tmp/aws-config-demo-bucket-name)" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false
```

Wait a few minutes (Config's evaluation isn't instantaneous), then re-run the `get-public-access-block`
check from Task 3 without touching the console or CLI in between. It should show all four settings back
to `true`, Config detected the drift and fixed it automatically.

## Acceptance criteria: you're done when:

- [ ] `describe-configuration-recorder-status` shows `"recording": true`.
- [ ] `describe-compliance-by-config-rule` for `s3-bucket-level-public-access-prohibited` shows your
  bucket evaluated (compliant after remediation).
- [ ] You triggered manual remediation once and confirmed the bucket's public access block flipped to
  fully blocked.
- [ ] After re-breaking the bucket with automatic remediation enabled, it self-healed with **no manual
  action from you**, verified with the `get-public-access-block` check, not just assumed.
- [ ] You can explain why manual-before-automatic is the right rollout order for remediation.
