# Exercise: Terraform Compliance as Code

**Covers:** [AWS Config, Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
and [`../TUTORIAL.md`](../TUTORIAL.md), read the tutorial first if you haven't.

Do this yourself, in Terraform, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

`start/main.tf` is northwind-analytics' actual Terraform for its data-export bucket, real,
production-shaped HCL, deployed and working, and **completely un-monitored**. It has the exact same
public-access misconfiguration as the console/CLI versions of this exercise, mirroring the
[2017 Deep Root Analytics exposure](https://www.upguard.com/breaches/the-rnc-files). The difference this
time: you're going to fix the *systemic* gap, not just this one bucket, by making compliance monitoring
itself part of the Terraform module.

```bash
cd start/
terraform init
terraform apply
```

Confirm it's public:

```bash
terraform output bucket_name
aws s3api get-bucket-policy-status --bucket "$(terraform output -raw bucket_name)"
```

## Task 1: build `complete/`: add Config as Terraform-managed resources

Starting from a copy of `start/main.tf`, build `complete/main.tf` adding:

1. Two IAM roles as Terraform resources: one for the Config recorder (trusted by
   `config.amazonaws.com`, the `AWS_ConfigRole` managed policy attached, plus an inline policy scoped to
   your delivery bucket only), one for SSM Automation remediation (trusted by `ssm.amazonaws.com`, an
   inline policy scoped to `s3:GetBucketPublicAccessBlock`/`s3:PutBucketPublicAccessBlock` on your data
   bucket's ARN only, no `*` resources on either role).
2. A second `aws_s3_bucket` for Config's delivery channel.
3. `aws_config_configuration_recorder` and `aws_config_delivery_channel`, wired to the roles/bucket
   above, with `allSupported = true` and global resource types included.
4. An `aws_config_configuration_recorder_status` resource set `is_enabled = true` (Terraform's equivalent
   of `start-configuration-recorder`, creating a recorder resource does not start it either).
5. An `aws_config_config_rule` for `S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED`.
6. An `aws_config_remediation_configuration` targeting
   `AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock`, with `automatic = true` from the start this
   time (justify in your own notes why that's a defensible default here, unlike the console/CLI
   exercises' manual-first rollout, hint: what's different about verifying a change through
   `terraform plan` before it ever reaches a real account?).

## Task 2: apply, then prove drift gets caught

```bash
cd complete/
terraform init
terraform plan   # review before applying, as always
terraform apply
```

Then simulate a real-world drift scenario Terraform itself wouldn't catch until the next `plan`, someone changes the bucket's public access setting **outside Terraform**, directly via the CLI (this is
exactly how the original Deep Root Analytics-shaped mistake actually happens: an ad-hoc console/CLI
change nobody put through review):

```bash
aws s3api put-public-access-block \
  --bucket "$(terraform output -raw bucket_name)" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false
```

Wait a few minutes, then check, without running `terraform apply` again, whether the bucket healed:

```bash
aws s3api get-public-access-block --bucket "$(terraform output -raw bucket_name)"
```

## Task 3: reasoning (no commands, just think it through)

`terraform plan` would eventually show this drift too, the next time someone runs it, but only the next
time someone runs it. Explain, in your own words, why that's not the same guarantee as AWS Config's
auto-remediation, and why a mature setup uses **both**: Terraform for the intended, reviewed state, and
Config for continuously enforcing it between deploys.

## Acceptance criteria: you're done when:

- [ ] `complete/main.tf` provisions the recorder, delivery channel, rule, and remediation configuration
  entirely as Terraform resources, no manual CLI/console steps required to reach a working state.
- [ ] Neither IAM role in `complete/` uses a `*` resource in its inline policy.
- [ ] `terraform apply` succeeds and `aws configservice describe-configuration-recorder-status` confirms
  recording is active.
- [ ] After the manual drift in Task 2, the bucket self-healed **without a `terraform apply`**, confirmed with `get-public-access-block`.
- [ ] You can explain, in your own words, why Terraform alone (periodic `plan`/`apply`) and Config alone
  (continuous but not the source of truth for intended state) are each incomplete without the other.
