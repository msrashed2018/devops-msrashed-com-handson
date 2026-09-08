# Exercise: CloudFormation Compliance as Code

**Covers:** [AWS Config, Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
and [`../TUTORIAL.md`](../TUTORIAL.md), read the tutorial first if you haven't.

Do this yourself, in CloudFormation, in order. Don't open `ANSWER.md` until you've attempted each step.
If you've already done `../terraform-compliance-as-code/`, notice where CloudFormation's idiom genuinely
differs from Terraform's, not just the syntax.

## The scenario

Same northwind-analytics data-export bucket, same [2017 Deep Root Analytics](https://www.upguard.com/breaches/the-rnc-files)-shaped
exposure, this time deployed and (eventually) monitored as a native CloudFormation stack, the path a
team standardized on AWS-native tooling (no Terraform dependency) would actually take.

```bash
aws cloudformation deploy \
  --template-file start/template.yaml \
  --stack-name northwind-analytics-exports-baseline \
  --capabilities CAPABILITY_NAMED_IAM

BUCKET=$(aws cloudformation describe-stacks --stack-name northwind-analytics-exports-baseline \
  --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" --output text)
aws s3api get-bucket-policy-status --bucket "$BUCKET"
```

## Task 1: build `complete/template.yaml`

Starting from a copy of `start/template.yaml`, add:

1. A second `AWS::S3::Bucket` for Config's delivery channel.
2. An `AWS::IAM::Role` for the Config recorder, trust policy for `config.amazonaws.com`, the
   `AWS_ConfigRole` managed policy, plus an inline policy scoped to your delivery bucket's ARN only.
3. An `AWS::IAM::Role` for SSM Automation remediation, trust policy for `ssm.amazonaws.com`, an inline
   policy scoped to `s3:GetBucketPublicAccessBlock`/`s3:PutBucketPublicAccessBlock` on your data bucket's
   ARN only. Neither role should use `Resource: "*"`.
4. `AWS::Config::ConfigurationRecorder` and `AWS::Config::DeliveryChannel`, `AllSupported: true`,
   `IncludeGlobalResourceTypes: true`.
5. `AWS::Config::ConfigRule` for `S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED`.
6. `AWS::Config::RemediationConfiguration` targeting
   `AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock`, `Automatic: true`, `BucketName` as a
   `ResourceValue` of `RESOURCE_ID`.

**Before deploying**, run:

```bash
aws cloudformation validate-template --template-body file://complete/template.yaml
```

**Investigate before you write the recorder/delivery-channel resources**: does CloudFormation's
`AWS::Config::ConfigurationRecorder` need an equivalent of Terraform's separate "start recording"
resource, or does creating it start recording automatically once the delivery channel also exists? Write
down your answer, then check it against `ANSWER.md`.

## Task 2: deploy and prove drift gets caught

```bash
aws cloudformation deploy \
  --template-file complete/template.yaml \
  --stack-name northwind-analytics-config-compliance \
  --capabilities CAPABILITY_NAMED_IAM
```

Then, exactly as in the Terraform exercise, make a change directly against the live account, outside
CloudFormation entirely:

```bash
BUCKET=$(aws cloudformation describe-stacks --stack-name northwind-analytics-config-compliance \
  --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" --output text)

aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false
```

Wait a few minutes, then check, without touching CloudFormation again, whether it healed.

## Task 3: reasoning (no commands)

`../terraform-compliance-as-code/`'s Task 3 asked why Terraform alone isn't enough. Answer the same
question here for CloudFormation specifically, and add one more: what does CloudFormation give you (drift
detection, StackSets for multi-account rollout, no third-party provider dependency) that would matter to
a team deciding between this and Terraform for exactly this pattern?

## Acceptance criteria: you're done when:

- [ ] `aws cloudformation validate-template` succeeds against `complete/template.yaml`.
- [ ] Neither IAM role uses `Resource: "*"`.
- [ ] After `deploy`, `describe-configuration-recorder-status` confirms recording is active, and you can
  say, correctly, whether that required an extra resource beyond the recorder + delivery channel.
- [ ] After the manual drift in Task 2, the bucket self-healed with **no CloudFormation deploy**, verified with `get-public-access-block`.
- [ ] You can name at least one concrete reason a real enterprise platform team would pick
  CloudFormation over Terraform for this exact pattern, and one reason they'd pick the reverse.
