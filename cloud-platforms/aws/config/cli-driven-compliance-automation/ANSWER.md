# Answer: CLI-Driven Compliance Automation

Every command below is real and current (verified against the AWS CLI reference at the time this was
written), run them in order. `<ACCOUNT_ID>` / `<REGION>` / `<DATA_BUCKET>` stand in for values you
should substitute from your own environment.

```bash
ACCOUNT_ID="$(aws sts get-caller-identity --query Account --output text)"
REGION="$(aws configure get region)"
DATA_BUCKET="$(cat /tmp/aws-config-cli-demo-bucket-name)"
DELIVERY_BUCKET="aws-config-cli-demo-delivery-$(date +%s | tail -c 6)"
```

## Task 1: delivery bucket and IAM roles

```bash
# Delivery bucket
aws s3api create-bucket --bucket "${DELIVERY_BUCKET}" --region "${REGION}" \
  $( [ "${REGION}" != "us-east-1" ] && echo "--create-bucket-configuration LocationConstraint=${REGION}" )

# Recorder role
cat > /tmp/config-trust.json <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"config.amazonaws.com"},"Action":"sts:AssumeRole"}]}
EOF
aws iam create-role --role-name aws-config-cli-demo-recorder-role \
  --assume-role-policy-document file:///tmp/config-trust.json
aws iam attach-role-policy --role-name aws-config-cli-demo-recorder-role \
  --policy-arn arn:aws:iam::aws:policy/service-role/AWS_ConfigRole

cat > /tmp/config-s3-write.json <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":["s3:PutObject","s3:GetBucketAcl"],
"Resource":["arn:aws:s3:::${DELIVERY_BUCKET}","arn:aws:s3:::${DELIVERY_BUCKET}/*"]}]}
EOF
aws iam put-role-policy --role-name aws-config-cli-demo-recorder-role \
  --policy-name aws-config-cli-demo-recorder-policy --policy-document file:///tmp/config-s3-write.json

# Remediation role
cat > /tmp/ssm-trust.json <<'EOF'
{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Principal":{"Service":"ssm.amazonaws.com"},"Action":"sts:AssumeRole"}]}
EOF
aws iam create-role --role-name aws-config-cli-demo-remediation-role \
  --assume-role-policy-document file:///tmp/ssm-trust.json

cat > /tmp/ssm-remediation.json <<EOF
{"Version":"2012-10-17","Statement":[{"Effect":"Allow",
"Action":["s3:GetBucketPublicAccessBlock","s3:PutBucketPublicAccessBlock"],
"Resource":"arn:aws:s3:::${DATA_BUCKET}"}]}
EOF
aws iam put-role-policy --role-name aws-config-cli-demo-remediation-role \
  --policy-name aws-config-cli-demo-remediation-policy --policy-document file:///tmp/ssm-remediation.json

sleep 10  # let IAM role trust policies propagate
```

## Task 2: enable recording

```bash
aws configservice put-configuration-recorder \
  --configuration-recorder name=cli-demo-recorder,roleARN=arn:aws:iam::${ACCOUNT_ID}:role/aws-config-cli-demo-recorder-role \
  --recording-group allSupported=true,includeGlobalResourceTypes=true

aws configservice put-delivery-channel \
  --delivery-channel '{"name":"cli-demo-channel","s3BucketName":"'"${DELIVERY_BUCKET}"'"}'

aws configservice start-configuration-recorder --configuration-recorder-name cli-demo-recorder
```

**Verify:**

```bash
aws configservice describe-configuration-recorder-status --configuration-recorder-names cli-demo-recorder
# Expect: "recording": true, "lastStatus": "SUCCESS"
```

## Task 3: add the managed rule

```bash
aws configservice put-config-rule --config-rule '{
  "ConfigRuleName": "s3-bucket-level-public-access-prohibited-cli-demo",
  "Source": {"Owner": "AWS", "SourceIdentifier": "S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED"}
}'

sleep 90  # give Config time to run the first evaluation

aws configservice describe-compliance-by-config-rule \
  --config-rule-names s3-bucket-level-public-access-prohibited-cli-demo
```

You should see your `${DATA_BUCKET}` listed with `"ComplianceType": "NON_COMPLIANT"`.

## Task 4: remediation

```bash
# Manual first
aws configservice put-remediation-configurations --remediation-configurations '[{
  "ConfigRuleName": "s3-bucket-level-public-access-prohibited-cli-demo",
  "TargetType": "SSM_DOCUMENT",
  "TargetId": "AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock",
  "TargetVersion": "1",
  "Automatic": false,
  "Parameters": {
    "AutomationAssumeRole": {"StaticValue": {"Values": ["arn:aws:iam::'"${ACCOUNT_ID}"':role/aws-config-cli-demo-remediation-role"]}},
    "BucketName": {"ResourceValue": {"Value": "RESOURCE_ID"}}
  }
}]'

aws configservice start-remediation-execution \
  --config-rule-name s3-bucket-level-public-access-prohibited-cli-demo \
  --resource-keys resourceType=AWS::S3::Bucket,resourceId="${DATA_BUCKET}"

sleep 30
aws s3api get-public-access-block --bucket "${DATA_BUCKET}"
# Expect all four settings true

# Now flip to automatic
aws configservice put-remediation-configurations --remediation-configurations '[{
  "ConfigRuleName": "s3-bucket-level-public-access-prohibited-cli-demo",
  "TargetType": "SSM_DOCUMENT",
  "TargetId": "AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock",
  "TargetVersion": "1",
  "Automatic": true,
  "MaximumAutomaticAttempts": 3,
  "RetryAttemptSeconds": 60,
  "Parameters": {
    "AutomationAssumeRole": {"StaticValue": {"Values": ["arn:aws:iam::'"${ACCOUNT_ID}"':role/aws-config-cli-demo-remediation-role"]}},
    "BucketName": {"ResourceValue": {"Value": "RESOURCE_ID"}}
  }
}]'

# Re-break the bucket
aws s3api put-public-access-block --bucket "${DATA_BUCKET}" \
  --public-access-block-configuration BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

# Wait, then check WITHOUT running any remediation command yourself
sleep 180
aws s3api get-public-access-block --bucket "${DATA_BUCKET}"
# Expect all four settings back to true, Config's own configuration-change
# trigger detected the drift and invoked the automation without your involvement
```

## Task 5: configuration history as an incident-response tool

```bash
aws configservice get-resource-config-history \
  --resource-type AWS::S3::Bucket \
  --resource-id "${DATA_BUCKET}"
```

Walk the `configurationItems` array in order (Config returns most-recent-first). You should be able to
match roughly four distinct states: the original public policy from `start/setup-vulnerable-bucket.sh`,
the state right after your manual remediation, the state right after your deliberate re-break, and the
state after automatic remediation fixed it again. Each item's `configurationItemCaptureTime` gives you
the exact timestamp, precisely the "what did this look like, and exactly when" query `../TUTORIAL.md`
calls out as the underrated incident-response payoff of Config's history feature.

## What you actually built

The same detection-and-remediation loop as the console-driven example, but as a script you could commit
to a repo, run in CI against a new account, or hand to another engineer to review before it runs, the
difference between "I clicked through this once" and "this is how our account gets configured, every
time, reviewably." Compare against `../terraform-compliance-as-code/` and
`../cloudformation-compliance-as-code/` for the declarative-infrastructure-as-code versions of the same
end state.
