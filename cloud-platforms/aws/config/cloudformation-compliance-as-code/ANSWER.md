# Answer: CloudFormation Compliance as Code

Resource type property names below were verified against the current
`docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/` pages for each `AWS::Config::*`
resource before writing (see `../TUTORIAL.md`'s Further Reading). The YAML parses cleanly with CFN
intrinsic tags (`!Ref`, `!GetAtt`, `!Sub`), run `aws cloudformation validate-template` and review the
change set yourself against your own account before deploying.

## Investigation answer: does the recorder need a separate "start" step?

**No, unlike the Terraform provider (which needs a distinct `aws_config_configuration_recorder_status`
resource), CloudFormation starts the recorder automatically as soon as both
`AWS::Config::ConfigurationRecorder` and `AWS::Config::DeliveryChannel` exist in the stack.** There's no
`AWS::Config::ConfigurationRecorderStatus` resource type to create. This is exactly the kind of idiom
difference worth noticing rather than blindly transliterating from the Terraform version of this
exercise, get the `DependsOn` ordering right (delivery channel depends on the recorder) and CloudFormation
handles the rest.

## `complete/template.yaml`

```yaml
AWSTemplateFormatVersion: "2010-09-09"
Description: >-
  northwind-analytics data-export bucket + AWS Config continuous compliance
  monitoring and auto-remediation, entirely as a native CloudFormation stack.

Resources:
  # --- The data bucket (same as start/, unchanged) ---------------------------
  ExportsBucket:
    Type: AWS::S3::Bucket
    Properties:
      BucketName: !Sub "northwind-analytics-exports-cfn-demo-${AWS::AccountId}-${AWS::Region}"
      PublicAccessBlockConfiguration:
        BlockPublicAcls: false
        BlockPublicPolicy: false
        IgnorePublicAcls: false
        RestrictPublicBuckets: false

  ExportsBucketPolicy:
    Type: AWS::S3::BucketPolicy
    Properties:
      Bucket: !Ref ExportsBucket
      PolicyDocument:
        Version: "2012-10-17"
        Statement:
          - Sid: PublicReadGetObject
            Effect: Allow
            Principal: "*"
            Action: s3:GetObject
            Resource: !Sub "${ExportsBucket.Arn}/*"

  # --- Config delivery bucket -------------------------------------------------
  ConfigDeliveryBucket:
    Type: AWS::S3::Bucket
    Properties:
      BucketName: !Sub "aws-config-cfn-demo-delivery-${AWS::AccountId}-${AWS::Region}"

  # --- IAM: Config recorder role (least privilege) ----------------------------
  ConfigRecorderRole:
    Type: AWS::IAM::Role
    Properties:
      RoleName: aws-config-cfn-demo-recorder-role
      AssumeRolePolicyDocument:
        Version: "2012-10-17"
        Statement:
          - Effect: Allow
            Principal:
              Service: config.amazonaws.com
            Action: sts:AssumeRole
      ManagedPolicyArns:
        - arn:aws:iam::aws:policy/service-role/AWS_ConfigRole
      Policies:
        - PolicyName: aws-config-cfn-demo-recorder-policy
          PolicyDocument:
            Version: "2012-10-17"
            Statement:
              - Effect: Allow
                Action:
                  - s3:PutObject
                  - s3:GetBucketAcl
                Resource:
                  - !GetAtt ConfigDeliveryBucket.Arn
                  - !Sub "${ConfigDeliveryBucket.Arn}/*"

  # --- IAM: SSM Automation remediation role (least privilege) ----------------
  RemediationRole:
    Type: AWS::IAM::Role
    Properties:
      RoleName: aws-config-cfn-demo-remediation-role
      AssumeRolePolicyDocument:
        Version: "2012-10-17"
        Statement:
          - Effect: Allow
            Principal:
              Service: ssm.amazonaws.com
            Action: sts:AssumeRole
      Policies:
        - PolicyName: aws-config-cfn-demo-remediation-policy
          PolicyDocument:
            Version: "2012-10-17"
            Statement:
              - Effect: Allow
                Action:
                  - s3:GetBucketPublicAccessBlock
                  - s3:PutBucketPublicAccessBlock
                Resource: !GetAtt ExportsBucket.Arn

  # --- AWS Config: recorder + delivery channel --------------------------------
  # CloudFormation starts recording automatically once BOTH the recorder and
  # the delivery channel exist, unlike the Terraform provider, there's no
  # separate "recorder status" resource to create here.
  ConfigRecorder:
    Type: AWS::Config::ConfigurationRecorder
    Properties:
      Name: cfn-demo-recorder
      RoleARN: !GetAtt ConfigRecorderRole.Arn
      RecordingGroup:
        AllSupported: true
        IncludeGlobalResourceTypes: true

  ConfigDeliveryChannel:
    Type: AWS::Config::DeliveryChannel
    Properties:
      Name: cfn-demo-channel
      S3BucketName: !Ref ConfigDeliveryBucket
    DependsOn: ConfigRecorder

  # --- Config rule + auto-remediation ------------------------------------------
  S3PublicAccessProhibitedRule:
    Type: AWS::Config::ConfigRule
    Properties:
      ConfigRuleName: s3-bucket-level-public-access-prohibited-cfn-demo
      Source:
        Owner: AWS
        SourceIdentifier: S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED
    DependsOn: ConfigRecorder

  S3PublicAccessProhibitedRemediation:
    Type: AWS::Config::RemediationConfiguration
    Properties:
      ConfigRuleName: !Ref S3PublicAccessProhibitedRule
      ResourceType: "AWS::S3::Bucket"
      TargetType: SSM_DOCUMENT
      TargetId: AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock
      TargetVersion: "1"
      Automatic: true
      MaximumAutomaticAttempts: 3
      RetryAttemptSeconds: 60
      ExecutionControls:
        SsmControls:
          ConcurrentExecutionRatePercentage: 10
          ErrorPercentage: 50
      Parameters:
        AutomationAssumeRole:
          StaticValue:
            Values:
              - !GetAtt RemediationRole.Arn
        BucketName:
          ResourceValue:
            Value: RESOURCE_ID

Outputs:
  BucketName:
    Value: !Ref ExportsBucket
  ConfigRecorderRoleArn:
    Value: !GetAtt ConfigRecorderRole.Arn
  RemediationRoleArn:
    Value: !GetAtt RemediationRole.Arn
```

Notice `!Ref S3PublicAccessProhibitedRule` in the remediation resource's `ConfigRuleName`, for
`AWS::Config::ConfigRule`, `Ref` returns the rule's name (not an ARN or ID), which is exactly the value
`RemediationConfiguration.ConfigRuleName` expects. Using the `Ref` instead of retyping the literal string
means renaming the rule only requires changing it in one place.

## Task 2: deploy and verify

```bash
aws cloudformation deploy \
  --template-file complete/template.yaml \
  --stack-name northwind-analytics-config-compliance \
  --capabilities CAPABILITY_NAMED_IAM

aws configservice describe-configuration-recorder-status \
  --configuration-recorder-names cfn-demo-recorder
# Expect: "recording": true

BUCKET=$(aws cloudformation describe-stacks --stack-name northwind-analytics-config-compliance \
  --query "Stacks[0].Outputs[?OutputKey=='BucketName'].OutputValue" --output text)

aws s3api put-public-access-block --bucket "$BUCKET" \
  --public-access-block-configuration \
  BlockPublicAcls=false,IgnorePublicAcls=false,BlockPublicPolicy=false,RestrictPublicBuckets=false

sleep 180

aws s3api get-public-access-block --bucket "$BUCKET"
# Expect all four settings back to true, no CloudFormation deploy in between
```

## Task 3: the reasoning answer

Same underlying point as the Terraform exercise: `aws cloudformation deploy` only re-asserts intended
state when someone runs it; Config's evaluation is continuous and event-driven, catching drift in the gap
between deploys that neither tool's own workflow can see on its own.

**What CloudFormation specifically gives you that's worth naming to a real platform team:** native
**drift detection** (`aws cloudformation detect-stack-drift`, CloudFormation can tell you a resource it
manages no longer matches the template, which is a genuinely different signal from Config's
compliance-rule evaluation and complements it), **StackSets** for deploying this exact stack across every
account in an AWS Organization from one operation with no separate tool, and **zero third-party provider
dependency**, everything here runs through AWS's own APIs with nothing to authenticate against or trust
outside AWS itself, which matters concretely to regulated shops that restrict third-party
Terraform Cloud/Enterprise dependencies or review every external tool in their supply chain.
**What would push the same team toward Terraform instead:** multi-cloud consistency (one tool, one state
model, if they also run GCP/Azure resources), a considerably larger and more mature module ecosystem for
non-AWS-native needs, and HCL's generally terser, more expression-friendly syntax for complex conditional
logic compared to CloudFormation's `Fn::If`/`Fn::Condition` intrinsic-function style.

## What you actually built

The AWS-native IaC version of the same detection-and-remediation loop as the console, CLI, and Terraform
examples, the version a team with no Terraform dependency, or one that specifically wants
StackSets-driven multi-account rollout and native drift detection, would actually ship.
