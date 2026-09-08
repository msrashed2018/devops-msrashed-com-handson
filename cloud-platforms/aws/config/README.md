# AWS Config

Hands-on labs for **AWS Config**, the service that continuously records resource configuration state
and evaluates it against compliance rules. Start with [`TUTORIAL.md`](TUTORIAL.md) for the full concept
walkthrough (what it is, how the recording/evaluation/remediation pipeline actually works, advanced
queries, retention, organization-wide rollout, how it compares to CloudTrail/Trusted Advisor/Security
Hub, Mermaid diagrams throughout), then work through whichever practice mode(s) below fit how you want
to build the muscle memory.

**Related tutorial:** [AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)

## Pattern 1 (✅ built): continuous compliance + auto-remediation

All four examples below teach the **same real-world pattern**, through a different tool: detect an S3
bucket that has been made publicly accessible, using the `s3-bucket-level-public-access-prohibited`
managed Config rule, and automatically remediate it back to private with the
`AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock` SSM Automation document. This is the exact gap
that let the [2017 Deep Root Analytics breach](https://www.upguard.com/breaches/the-rnc-files) (198
million US voter records exposed via a misconfigured public S3 bucket) go undetected for a week. See
`TUTORIAL.md`'s "Why This Matters" section for the full incident.

| # | Example | Practice mode | Status |
|---|---|---|---|
| 1 | [`console-driven-compliance-setup/`](console-driven-compliance-setup/) | AWS Console (point-and-click) | ✅ |
| 2 | [`cli-driven-compliance-automation/`](cli-driven-compliance-automation/) | AWS CLI (`aws configservice`) | ✅ |
| 3 | [`terraform-compliance-as-code/`](terraform-compliance-as-code/) | Terraform (compliance as code) | ✅ |
| 4 | [`cloudformation-compliance-as-code/`](cloudformation-compliance-as-code/) | AWS CloudFormation (AWS-native IaC) | ✅ |

Every example is a **guided-practice example**: `QUESTION.md` sets the exercise and the acceptance
criteria, `ANSWER.md` holds the full reference walkthrough, and you build `complete/` yourself. See the
repo's [`.claude/rules/example-structure.md`](../../../.claude/rules/example-structure.md) and
[`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md) for the exact contract (not
published to the public repo, but every example here follows it consistently).

## Planned patterns (⏳ not yet scaffolded)

`TUTORIAL.md` covers AWS Config's full feature surface; the patterns below are tracked so the gap
between "documented" and "hands-on practiceable" stays visible rather than silently forgotten (see
`.claude/rules/aws-handson.md`'s "Full feature-breadth coverage" section):

| # | Pattern | Would exercise |
|---|---|---|
| 2 | Custom Lambda / Guard rule authoring | Writing your own compliance logic instead of referencing an AWS managed rule |
| 3 | Conformance pack deployment | Bundling rules + remediation into one deployable unit |
| 4 | Multi-account aggregation | A `Configuration Aggregator` in a dedicated security-audit account |
| 5 | Organization-wide rollout | `put-organization-config-rule` / `put-organization-conformance-pack` |
| 6 | Advanced queries for incident response | `SelectResourceConfig` account-wide queries |

## Prerequisites (all four built examples)

- A real AWS account you're allowed to run test infrastructure in. **Use a sandbox/personal account,
  never a shared production account.** These exercises deliberately create a public S3 bucket for a few
  minutes; do this somewhere that can't surprise anyone else.
- AWS CLI v2 (`aws --version`) configured with credentials that can manage S3, IAM, Config, and Systems
  Manager in that account.
- For the Terraform example: Terraform >= 1.5 and the `hashicorp/aws` provider.
- For the CloudFormation example: nothing beyond the AWS CLI itself.
- Each example's own README lists anything additional specific to that practice mode.

> [!WARNING]
> Every resource these examples create is real and billed (S3 storage is negligible, but Config's
> per-configuration-item and per-rule-evaluation pricing applies the moment you start recording; see
> `TUTORIAL.md`'s "What It Costs" section). Follow each example's "Clean up" section when you're done.
> AWS Config keeps recording (and billing) until you explicitly stop and delete the recorder.
