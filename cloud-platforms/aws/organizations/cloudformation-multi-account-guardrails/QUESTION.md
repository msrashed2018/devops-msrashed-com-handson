# Exercise: Multi-Account Guardrails, as CloudFormation

## Scenario

`start/template.yaml` creates the `northwind-workloads` OU with zero custom SCPs, deployed against your
existing AWS Organization's root (you supply the root ID as a parameter). Extend it into
`complete/template.yaml`: express the same four guardrails as native `AWS::Organizations::Policy` resources,
the AWS-native infrastructure-as-code path, with no third-party provider dependency.

## Tasks

1. Get your organization's root ID: `aws organizations list-roots --query "Roots[0].Id" --output text`.
2. Deploy `start/template.yaml` with that root ID as the `OrganizationRootId` parameter.
3. In `complete/template.yaml`, add four `AWS::Organizations::Policy` resources (type
   `SERVICE_CONTROL_POLICY`), one per guardrail, with `TargetIds` pointing at the `WorkloadsOU` resource
   (via `!Ref`).
4. Deploy the updated stack and verify all four SCPs are attached.
5. **Extra**: add an `Outputs` section listing every guardrail policy's ID, the CloudFormation-native
   equivalent of the Terraform example's `attached_guardrails` output.

## Acceptance criteria

- [ ] `complete/template.yaml` is valid CloudFormation YAML (intrinsic functions parse correctly).
- [ ] Deploying it creates exactly four new `AWS::Organizations::Policy` resources, all targeting the
      `WorkloadsOU`.
- [ ] `aws organizations list-policies-for-target --target-id <ou-id> --filter SERVICE_CONTROL_POLICY` shows
      all four `northwind-*` policies after deployment.
- [ ] Every policy's `Content` property is expressed as native YAML (a mapping), not a hand-escaped JSON
      string.
- [ ] `aws cloudformation delete-stack` cleanly removes everything, including detaching every SCP first.

Don't read `ANSWER.md` until you've attempted every task.
