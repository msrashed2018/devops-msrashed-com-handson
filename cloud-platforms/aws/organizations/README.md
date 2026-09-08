# AWS Organizations & AWS Control Tower

Hands-on labs for **AWS Organizations** and **AWS Control Tower**, covered together in one service group
since Control Tower is built directly on top of Organizations and most enterprises adopt them as one decision.
Start with the tutorial: [`TUTORIAL.md`](TUTORIAL.md) covers AWS Organizations itself (accounts, OUs, service
control policies, resource control policies, delegated administration), and
[`TUTORIAL-control-tower.md`](TUTORIAL-control-tower.md) covers AWS Control Tower (landing zones, controls,
Account Factory) as the automation layer built on top of it. Then work through the practice-mode examples
below.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)

## Pattern 1 (✅ built): multi-account guardrails with OUs + SCPs

All four examples below teach the **same real-world pattern**, through a different tool: build an
organizational-unit structure for a growing company (**northwind-analytics**) and attach service control
policies enforcing four guardrails every enterprise landing zone reference architecture includes: deny leaving
the organization, deny disabling CloudTrail, restrict operations to approved regions, and lock down root-user
actions. This is exactly the class of guardrail whose *absence* turned a single compromised AWS account into
the end of a company: see [`TUTORIAL.md`](TUTORIAL.md)'s "Why This Matters" section for the full 2014 Code
Spaces incident.

| # | Example | Practice mode | Status |
|---|---|---|---|
| 1 | [`console-driven-multi-account-guardrails/`](console-driven-multi-account-guardrails/) | AWS Console (point-and-click) | ✅ |
| 2 | [`cli-driven-multi-account-guardrails/`](cli-driven-multi-account-guardrails/) | AWS CLI (`aws organizations`) | ✅ |
| 3 | [`terraform-multi-account-guardrails/`](terraform-multi-account-guardrails/) | Terraform (guardrails as code) | ✅ |
| 4 | [`cloudformation-multi-account-guardrails/`](cloudformation-multi-account-guardrails/) | AWS CloudFormation (AWS-native IaC) | ✅ |

Every example is a **guided-practice example**: `QUESTION.md` sets the exercise and the acceptance criteria,
`ANSWER.md` holds the full reference walkthrough, and you build `complete/` yourself. See
[`.claude/rules/example-structure.md`](../../../.claude/rules/example-structure.md) and
[`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md) for the exact contract (not published
to the public repo, but every example here follows it consistently).

> [!NOTE]
> This pattern deliberately scopes itself to **organizational units and policy**, not to creating new AWS
> member accounts. Provisioning a real new AWS member account needs a unique email address and can't be
> instantly and fully undone (closed accounts sit in a 90-day pending-reclaim window). See `TUTORIAL.md`'s
> "Accounts, the Management Account, and Member Accounts" section for why. If your sandbox AWS account is
> already the management account of an existing organization with member accounts, you can attach and test
> these SCPs against your existing OU structure instead of creating a new one.

## Planned patterns (⏳ not yet scaffolded)

Both tutorial files cover their service's full feature surface; the patterns below are tracked so the gap
between "documented" and "hands-on practiceable" stays visible (see
[`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md)'s "Full feature-breadth coverage"
section):

| # | Pattern | Would exercise |
|---|---|---|
| 2 | Resource control policies (RCPs) | Resource-side guardrails on S3/STS/KMS/Secrets Manager/SQS |
| 3 | Tag policies for org-wide cost allocation | Enforcing a consistent tagging schema across every account |
| 4 | Delegated administration handoff | Registering a security-audit account as delegated administrator for a service |
| 5 | Control Tower landing zone setup | Standing up a full landing zone in a disposable sandbox Organizations root |
| 6 | Control Tower control enablement | Enabling a specific preventive/detective/proactive control on an existing OU |
| 7 | Account Factory for Terraform (AFT) | Managing account provisioning as reviewable Terraform code |

## Prerequisites (all four built examples)

- An AWS account that is either **not yet part of any AWS Organization** (the bootstrap script creates one for
  you, becoming its management account) or is **already a management account** you're allowed to attach test
  SCPs in. **Use a sandbox/personal account, never a shared production account or a production organization's
  management account.**
- AWS CLI v2 (`aws --version`) configured with credentials that can manage `organizations:*` in that account.
- For the Terraform example: Terraform >= 1.5 and the `hashicorp/aws` provider.
- For the CloudFormation example: nothing beyond the AWS CLI itself.
- Each example's own README lists anything additional specific to that practice mode.

> [!WARNING]
> AWS Organizations itself is free (see `TUTORIAL.md`'s "What It Costs"), so this pattern creates no billed
> resources on its own. The risk here isn't cost, it's **scope**: an SCP attached at the wrong level of the
> tree can affect every account beneath it instantly. Follow each example's exact target scoping (a dedicated
> test OU, never the organization root) and its "Clean up" section when you're done.
