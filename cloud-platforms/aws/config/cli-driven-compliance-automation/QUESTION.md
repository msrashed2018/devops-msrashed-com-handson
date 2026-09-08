# Exercise: CLI-Driven Compliance Automation

**Covers:** [AWS Config, Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
and [`../TUTORIAL.md`](../TUTORIAL.md), read the tutorial first if you haven't.

Do this yourself, with real `aws configservice` commands, in order. Don't open `ANSWER.md` until you've
attempted each step. As you go, save every command you actually ran into a script under `complete/`, that script **is** your deliverable for this exercise.

## The scenario

Same as the console-driven example: `start/setup-vulnerable-bucket.sh` created a public data bucket
standing in for the [2017 Deep Root Analytics exposure](https://www.upguard.com/breaches/the-rnc-files).
This time, build the entire detection-and-remediation pipeline as a reviewable, rerunnable set of CLI
commands, the form a real platform team would actually check into a repo, not a set of console clicks
nobody can audit later.

## Task 1: provision the delivery bucket and IAM roles

Create, with the CLI:

1. An S3 bucket for Config's configuration snapshots.
2. An IAM role (`aws-config-cli-demo-recorder-role`) trusted by `config.amazonaws.com`, with the
   AWS-managed `AWS_ConfigRole` policy attached, plus an inline policy granting `s3:PutObject` and
   `s3:GetBucketAcl` on the delivery bucket only (not `*`).
3. A second IAM role (`aws-config-cli-demo-remediation-role`) trusted by `ssm.amazonaws.com`, with an
   inline policy granting only `s3:GetBucketPublicAccessBlock` and `s3:PutBucketPublicAccessBlock`,
   scoped to your data bucket's ARN (not `*`).

## Task 2: enable recording

Using `put-configuration-recorder`, `put-delivery-channel`, and `start-configuration-recorder`, in that
order (Config enforces this dependency order), enable recording of all supported resource types
including global resources, name the recorder `cli-demo-recorder`.

**Verify:**

```bash
aws configservice describe-configuration-recorder-status --configuration-recorder-names cli-demo-recorder
```

## Task 3: add the managed rule and confirm it flags your bucket

Add `S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED` as a Config rule named
`s3-bucket-level-public-access-prohibited-cli-demo`, unscoped.

**Verify** (allow a minute or two for the first evaluation):

```bash
aws configservice describe-compliance-by-config-rule \
  --config-rule-names s3-bucket-level-public-access-prohibited-cli-demo
```

## Task 4: remediation, manual first, then automatic

1. Call `put-remediation-configurations` with `Automatic: false`, targeting
   `AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock`, with `BucketName` as a `ResourceValue` of
   `RESOURCE_ID` and `AutomationAssumeRole` as a `StaticValue` of your remediation role's ARN.
2. Trigger it manually with `start-remediation-execution`, then confirm it worked with
   `get-public-access-block` on your data bucket.
3. Re-run `put-remediation-configurations`, this time with `Automatic: true` and
   `MaximumAutomaticAttempts: 3`.
4. Re-break the bucket (turn its public access block back off), wait a few minutes, and confirm, without
   running any further remediation command yourself, that it self-heals.

## Task 5: use the configuration history as an incident-response tool

Query the full change timeline for your data bucket:

```bash
aws configservice get-resource-config-history \
  --resource-type AWS::S3::Bucket \
  --resource-id <your-bucket-name>
```

Find, in the output, the exact configuration items corresponding to: the original public state, the
manual-remediation fix, the deliberate re-break, and the automatic re-fix. This is the same query a
real incident responder would run to answer "what did this bucket actually look like, and when."

## Acceptance criteria: you're done when:

- [ ] `complete/` contains a script capturing every command from Tasks 1-4, runnable start to finish
  against a fresh account.
- [ ] `describe-configuration-recorder-status` shows `"recording": true`.
- [ ] `describe-compliance-by-config-rule` shows your bucket evaluated by the rule.
- [ ] You've triggered manual remediation once and verified it worked.
- [ ] After re-breaking the bucket with automatic remediation enabled, it self-healed with **no
  remediation command run by you**, verified with `get-public-access-block`.
- [ ] `get-resource-config-history` output shows at least 4 distinct configuration items for your bucket,
  and you can point to which one corresponds to which event in the exercise.
