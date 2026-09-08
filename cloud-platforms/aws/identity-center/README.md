# AWS IAM Identity Center

Hands-on labs for **AWS IAM Identity Center**, the service that centrally manages single sign-on access to
every AWS account (and Identity-Center-integrated application) in an organization, replacing per-account IAM
users and their long-lived access keys. Start with [`TUTORIAL.md`](TUTORIAL.md) for the full concept
walkthrough (identity sources, permission sets, account assignments, ABAC, trusted identity propagation,
Mermaid diagrams throughout), then work through the practice-mode examples below.

**Related tutorial:** [AWS Cloud Architecture: Fundamentals and Account Structure](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure)
**Related cheat sheet:** [AWS CLI cheat sheet](https://craftops.msrashed.com/cheatsheets/aws-cli)

## Pattern 1 (✅ built): centralized permission sets + account assignments

All four examples below teach the **same real-world pattern**, through a different tool: northwind-analytics
has been manually creating IAM users with long-lived access keys for its platform team in every account, the
exact pattern behind the credential-leak statistics in `TUTORIAL.md`'s "Why This Matters" section. Migrate to
IAM Identity Center: create a `PlatformEngineers` group, a least-privilege `PlatformEngineerAccess` permission
set (never `AdministratorAccess`), and assign it to the northwind-analytics-dev account.

| # | Example | Practice mode | Status |
|---|---|---|---|
| 1 | [`console-driven-permission-sets/`](console-driven-permission-sets/) | AWS Console (point-and-click) | ✅ |
| 2 | [`cli-driven-permission-sets/`](cli-driven-permission-sets/) | AWS CLI (`aws sso-admin` / `aws identitystore`) | ✅ |
| 3 | [`terraform-permission-sets/`](terraform-permission-sets/) | Terraform (permission sets as code) | ✅ |
| 4 | [`cloudformation-permission-sets/`](cloudformation-permission-sets/) | AWS CloudFormation (AWS-native IaC) | ✅ |

Every example is a **guided-practice example**: `QUESTION.md` sets the exercise and the acceptance criteria,
`ANSWER.md` holds the full reference walkthrough, and you build `complete/` yourself. See
[`.claude/rules/example-structure.md`](../../../.claude/rules/example-structure.md) and
[`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md) for the exact contract (not published
to the public repo, but every example here follows it consistently).

> [!NOTE]
> Every example assumes **IAM Identity Center is already enabled** in your sandbox account or organization.
> Enabling it the first time is a one-time, free, fast operation (unlike AWS Control Tower's landing zone
> setup), and each example's `init/` walks through confirming it's enabled (or enabling it, for a standalone
> account not managed by AWS Organizations) before the exercise itself starts.

## Planned patterns (⏳ not yet scaffolded)

`TUTORIAL.md` covers Identity Center's full feature surface; the patterns below are tracked so the gap
between "documented" and "hands-on practiceable" stays visible (see
[`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md)'s "Full feature-breadth coverage"
section):

| # | Pattern | Would exercise |
|---|---|---|
| 2 | Attribute-based access control (ABAC) | Session-tag-driven access instead of explicit per-account assignments |
| 3 | External identity provider federation | Connecting an IdP (Okta/Entra ID/Google Workspace) as the identity source |
| 4 | Delegated administration handoff | Registering a security-audit account as delegated administrator for Identity Center |
| 5 | Trusted identity propagation | Per-user data access through a downstream analytics service |

## Prerequisites (all four built examples)

- A real AWS account you're allowed to run test infrastructure in. **Use a sandbox/personal account, never a
  shared production account.**
- AWS CLI v2 (`aws --version`) configured with credentials that can manage `sso:*` and `identitystore:*` in
  that account.
- For the Terraform example: Terraform >= 1.5 and the `hashicorp/aws` provider.
- For the CloudFormation example: nothing beyond the AWS CLI itself.
- Each example's own README lists anything additional specific to that practice mode.

> [!WARNING]
> AWS IAM Identity Center itself is free (see `TUTORIAL.md`'s "What It Costs"), so this pattern creates no
> billed resources on its own. Follow each example's "Clean up" section when you're done regardless, since a
> leftover permission set and account assignment is exactly the kind of unreviewed access this document argues
> against leaving lying around, even in a sandbox account.
