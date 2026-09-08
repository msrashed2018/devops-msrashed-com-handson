# AWS Organizations: Multi-Account Governance at Scale

**Part 1 of 2** for this service group. This file covers **AWS Organizations** itself: accounts, organizational
units, service control policies, and the other policy types Organizations gives you to govern many AWS
accounts as one. Part 2, [`TUTORIAL-control-tower.md`](TUTORIAL-control-tower.md), covers **AWS Control
Tower**, the opinionated automation layer AWS built on top of Organizations to stand up and operate a
multi-account landing zone without hand-assembling every guardrail yourself. Read this part first: Control
Tower's own vocabulary (landing zone, guardrail, account factory) only makes sense once you understand the
Organizations primitives it's automating.

## Table of Contents

- [🎯 What You'll Learn](#-what-youll-learn)
- [Why This Matters](#why-this-matters)
- [What AWS Organizations Actually Is](#what-aws-organizations-actually-is)
- [Accounts, the Management Account, and Member Accounts](#accounts-the-management-account-and-member-accounts)
- [Organizational Units: Grouping Accounts for Policy](#organizational-units-grouping-accounts-for-policy)
- [Service Control Policies: the Permission Ceiling](#service-control-policies-the-permission-ceiling)
- [Resource Control Policies: the Resource-Side Counterpart](#resource-control-policies-the-resource-side-counterpart)
- [Other Policy Types: Tag, Backup, and AI Services Opt-Out](#other-policy-types-tag-backup-and-ai-services-opt-out)
- [Consolidated Billing and Cost Allocation](#consolidated-billing-and-cost-allocation)
- [Delegated Administration](#delegated-administration)
- [Trusted Access for AWS Services](#trusted-access-for-aws-services)
- [How SCP Evaluation Actually Works](#how-scp-evaluation-actually-works)
- [IAM: What Organizations Needs to Do Its Job](#iam-what-organizations-needs-to-do-its-job)
- [AWS Organizations vs. IAM vs. AWS Control Tower vs. AWS Config](#aws-organizations-vs-iam-vs-aws-control-tower-vs-aws-config)
- [What It Costs](#what-it-costs)
- [Common Mistakes](#common-mistakes)
- [Where to Practice](#where-to-practice)
- [Further Reading](#further-reading)

## 🎯 What You'll Learn

- What AWS Organizations is, and why "one AWS account per team, no guardrails" is a governance failure
  waiting to happen, not just an inconvenience.
- How the management account, member accounts, the organization root, and organizational units (OUs) fit
  together as a tree you can attach policy to at any level.
- How service control policies (SCPs) set the *maximum possible* permissions for every principal in an
  account, no matter what their own IAM policy says, and how that differs from an IAM permissions boundary.
- Resource control policies (RCPs), the newer resource-side counterpart to SCPs, and when you need one
  instead of (or alongside) an SCP.
- Tag policies, backup policies, and AI services opt-out policies: the other three policy types Organizations
  supports, and what each actually governs.
- How SCP evaluation actually combines with IAM policies to produce an effective permission, and the most
  common mistake that trips up engineers moving from single-account to multi-account thinking.
- Delegated administration: letting a security or audit team manage Organizations-integrated services (Config,
  GuardDuty, Security Hub) without handing them management-account access.

## Why This Matters

> [!IMPORTANT]
> On June 17, 2014, an attacker gained access to the AWS console of **Code Spaces**, a source-code hosting
> and project-management service, through a phishing or credential-compromise attack (reporting from the time
> didn't pin the exact initial vector, but the account itself was the single point of failure). Code Spaces
> operated its entire business, including its backups, inside **one AWS account**. When the company tried to
> regain control by rotating the compromised console password, the attacker had already provisioned backup
> logins in anticipation of exactly that response. Over the following hours the attacker systematically deleted
> EC2 instances, EBS volumes, S3 buckets, and every backup Code Spaces had, because every one of those backups
> lived in the same blast radius as the thing they were meant to protect. Code Spaces closed permanently within
> days; recovering and refunding customers was, in the company's own words, financially unrecoverable. Source:
> [The Register, "Code Spaces destroyed by ‘security incident'"](https://www.theregister.com/2014/06/18/code_spaces_destroyed/)
> and [csoonline.com](https://www.csoonline.com/article/547518/disaster-recovery-code-spaces-forced-to-close-its-doors-after-security-incident.html).

The lesson the industry took from Code Spaces was not "use a stronger password." It was: **a single AWS
account, with a single set of credentials able to touch everything in it, is one incident away from total
loss.** Every well-architected multi-account strategy since (the AWS Well-Architected Framework's own
"Organizing Your AWS Environment Using Multiple Accounts" whitepaper opens with almost exactly this framing)
exists to make sure a compromised credential, a fat-fingered `terraform destroy`, or a single team's mistake
stays contained to the account it happened in, and that no one, not even a compromised administrator, can
casually disable the org's own safety net (leaving the organization, turning off the audit trail, deleting
backups the same instant the primary copy is deleted).

AWS Organizations is the service that turns "many AWS accounts" from a spreadsheet of unrelated logins into
one governed estate: one place to see every account, one tree to attach guardrail policies to, one console to
reason about consolidated billing, and (critically) a way to make the guardrails themselves un-disable-able by
the very engineers working inside the accounts they protect.

## What AWS Organizations Actually Is

**AWS Organizations lets you centrally manage and govern multiple AWS accounts as a single organization.**
Think of it as the difference between an air-traffic control tower and a field of unrelated pilots on open
radio silence: individual pilots (accounts) still fly their own routes day to day, but the tower (Organizations)
sees every one of them on one board, can mandate that nobody flies through restricted airspace, and can ground
a plane that breaks the rules, all without needing to fly the plane itself.

Practically, Organizations gives you:

- **One management account** that owns the organization and can create, invite, and (with real care) remove
  member accounts.
- **A tree structure** (the organization root, at the top, with organizational units and accounts nested
  beneath it) you attach policy to at any level, and every account below inherits it.
- **Policy types** you can attach at any point in that tree: service control policies, resource control
  policies, tag policies, backup policies, and AI services opt-out policies.
- **Consolidated billing**: one invoice, volume-pricing tiers and Reserved Instance/Savings Plans sharing
  computed across every linked account, while each account still gets its own itemized usage.
- **Trusted access**: a controlled way to let another AWS service (Config, GuardDuty, Security Hub, CloudTrail,
  Control Tower itself) act across every account in the organization from one place.

```mermaid
flowchart TD
    root["Organization Root<br/>(top of the tree)"]
    mgmt["Management Account<br/>northwind-analytics-management<br/>(owns the org, billing, and org-wide policy)"]
    ouSec["Security OU"]
    ouWorkloads["Workloads OU"]
    ouSandbox["Sandbox OU"]
    acctAudit["security-audit account"]
    acctLog["log-archive account"]
    acctDev["northwind-analytics-dev"]
    acctProd["northwind-analytics-prod"]
    acctSandbox["individual sandbox accounts"]

    root --> mgmt
    root --> ouSec
    root --> ouWorkloads
    root --> ouSandbox
    ouSec --> acctAudit
    ouSec --> acctLog
    ouWorkloads --> acctDev
    ouWorkloads --> acctProd
    ouSandbox --> acctSandbox

    class mgmt accent
    class ouSec,ouWorkloads,ouSandbox info
    class acctAudit,acctLog ok
    class acctDev,acctProd warn
    class acctSandbox muted

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*A representative organization tree for a growing company: one management account at the top, a Security OU
holding the accounts that watch everything else, a Workloads OU holding the accounts that actually run the
product, and a Sandbox OU for low-stakes experimentation. Every account inherits every policy attached above
it in the tree.*

> [!NOTE]
> This whole document uses **northwind-analytics** as its running example, the same fictional company used
> throughout this repo's AWS Config demos, now imagined as it grows from one flat AWS account into a properly
> governed multi-account estate.

## Accounts, the Management Account, and Member Accounts

**The management account is the one account that can create the organization, invite or create other
accounts, and see the whole tree.** It used to be called the "master account"; AWS renamed it in 2021 to
remove the loaded terminology, and current documentation and APIs consistently say "management account" now.
Every other account you add is a **member account**.

Two things about the management account matter more than anywhere else in this document:

- **The management account should run nothing.** No application workloads, no test resources, nothing that
  a developer needs day-to-day access to. Its only job is owning the organization, billing, and org-wide
  policy. The fewer people who ever need credentials in it, the smaller the blast radius if one of those
  credentials leaks.
- **SCPs never restrict the management account itself.** This is a real, current limitation, not a bug:
  service control policies apply to every account in the organization *except* the management account. If you
  need the management account itself locked down, you do it with IAM policy and strict access controls, not
  an SCP.

You add member accounts one of two ways: **`CreateAccount`**, which has AWS provision a brand-new AWS account
owned by your organization (needs a unique email address per account, since AWS accounts are keyed by email),
or **`InviteAccountToOrganization`**, which brings an already-existing standalone AWS account into your
organization once its owner accepts.

> [!WARNING]
> Creating a new member account is not something to do casually in a lab. A newly created account can't be
> fully deleted the same way you'd delete an S3 bucket: you close it (`CloseAccount`), and AWS holds it in a
> **90-day pending-closure window** before it's permanently reclaimed, during which it's still technically
> associated with your organization. Each account also needs its own, genuinely unique email address you
> control. The hands-on pattern in this service group deliberately scopes itself to organizational units and
> policy (which you *can* create and tear down cleanly) rather than to creating throwaway member accounts.

## Organizational Units: Grouping Accounts for Policy

**An organizational unit (OU) is a folder for accounts that you attach policy to instead of attaching policy
to each account one at a time.** OUs can nest (an OU inside an OU), up to five levels deep below the root,
and every policy attached to an OU applies to every account and every nested OU beneath it.

The pattern nearly every AWS reference architecture converges on, and the one this service group's hands-on
example builds, looks like this:

| OU | Holds | Typical guardrail intent |
|---|---|---|
| **Security** | A dedicated audit account, a dedicated log-archive account | Tightest possible restrictions; almost nobody logs in interactively |
| **Workloads** (or **Production** / **Non-Production** split) | The accounts that actually run application infrastructure | Guardrails that stop catastrophic mistakes (leaving the org, disabling the audit trail, operating outside approved regions) without blocking normal engineering work |
| **Sandbox** | Individual or team experimentation accounts | Looser guardrails, often with automatic teardown policies, so exploration doesn't turn into an ungoverned dumping ground |
| **Suspended** | Accounts pending closure | Deny-everything, so a closed-but-not-yet-reclaimed account can't be quietly reactivated and misused |

> [!TIP]
> **Best Practice**: design your OU structure around **how you want to apply policy**, not around your org
> chart. A common mistake is one OU per team; the moment two teams need the same guardrails, you're
> copy-pasting SCPs instead of attaching one policy once. Group accounts by their *risk profile and required
> controls* (production vs. non-production, regulated vs. not, who can access it) and let team-level
> distinctions live in tags and IAM instead.

## Service Control Policies: the Permission Ceiling

**A service control policy (SCP) sets the maximum permissions available to every principal, including the
account's own root user, in every account it's attached to.** This is the single most important mental model
shift moving from single-account IAM to multi-account governance: an SCP is never a grant. Attaching an SCP to
an account never gives that account's principals a single new permission. It only ever takes permissions away
by defining a ceiling that IAM policies, no matter how permissive, cannot rise above.

```mermaid
flowchart LR
    scp["SCP ceiling<br/>(attached at OU or account)"]
    iam["IAM policy<br/>(attached to the user/role)"]
    eff["Effective permission<br/>= intersection"]

    scp -->|"defines the maximum"| eff
    iam -->|"defines what's granted<br/>within that maximum"| eff

    class scp crit
    class iam info
    class eff ok

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*An SCP never grants; it only ever narrows. A principal's real, effective permission is always the
intersection of what their IAM policy allows and what every SCP in their account's inheritance chain permits.*

By default, a brand-new organization ships one SCP, `FullAWSAccess`, attached to the root, which allows
everything, i.e. it changes nothing until you attach a more restrictive policy alongside or instead of it.
The four SCPs nearly every enterprise landing zone reference architecture includes, and the ones this service
group's hands-on pattern has you author and attach, are:

1. **Deny leaving the organization** (`organizations:LeaveOrganization`). Without this, any principal with
   enough IAM permission in a member account can unilaterally detach that account from all organizational
   oversight, including every other SCP protecting it.
2. **Deny disabling the audit trail** (`cloudtrail:StopLogging`, `cloudtrail:DeleteTrail`,
   `cloudtrail:UpdateTrail` narrowed to prevent turning it off). If an incident happens, the last thing you
   want is discovering the attacker (or a panicking engineer) turned off the very logs you need to investigate.
3. **Region restriction**: deny nearly every action unless the request's region is on an explicit allow-list
   (with the handful of always-global services, like IAM and CloudFront, carved out by `aws:RequestedRegion`
   condition exceptions). This is one of the most common SCPs in regulated industries: it makes "an attacker
   spun up cryptomining infrastructure in a region nobody was watching" structurally impossible.
4. **Root user lockdown** (`aws:PrincipalArn` targeting the root user ARN pattern, denying everything except
   the narrow set of actions that genuinely require root, like closing the account). AWS Organizations
   actually ships a version of this automatically now: as of mid-2026, new organizations created through the
   console get **account-departure security controls applied by default** (source:
   [AWS What's New, July 2026](https://aws.amazon.com/about-aws/whats-new/2026/07/aws-organizations-security-controls-new-orgs-console/)),
   which is exactly the kind of automatic, no-longer-optional guardrail this whole document is arguing for.

> [!TIP]
> **Best Practice**: as of September 2025, SCPs support the **complete IAM policy language**, including
> `NotResource` (scope an exception to specific resource ARNs instead of a blanket allow), `Condition` keys
> inside `Allow` statements (context-aware permissions, not just flat denies), and targeting individual
> resource ARNs instead of only wildcards. Before that expansion, SCPs were commonly written as `Deny`-only
> policies because `Allow` SCPs used to behave more like an all-or-nothing safelist; the modern policy
> language lets you write far more surgical guardrails than older blog posts and reference architectures show.

## Resource Control Policies: the Resource-Side Counterpart

**A resource control policy (RCP) is the resource-side mirror of an SCP: instead of capping what a principal
can do, it caps what can be done to a resource, regardless of which principal is asking.** AWS introduced RCPs
in November 2024 specifically because SCPs, being principal-centric, structurally cannot stop a *different
organization's* principal, or an anonymous/public request, from reaching a resource. RCPs currently apply to
Amazon S3, AWS STS, AWS KMS, AWS Secrets Manager, and Amazon SQS.

| | Service control policy (SCP) | Resource control policy (RCP) |
|---|---|---|
| Caps | What a principal in the account can do | What can be done to a resource in the account |
| Stops | Your own principals exceeding a boundary | *Any* principal, including external/anonymous ones, exceeding a boundary on a resource |
| Classic use case | "No one in this account can disable CloudTrail" | "No S3 bucket in this account can ever become publicly reachable, no matter what bucket policy someone attaches" |
| Applies to | Every service | Only S3, STS, KMS, Secrets Manager, SQS today |

> [!NOTE]
> A concrete RCP use case worth knowing even if you don't build it hands-on yet: **deny any S3 request that
> doesn't come from inside your organization** (`aws:PrincipalOrgID` condition), enforced at the resource
> level so it holds even if someone in a member account attaches an overly permissive bucket policy directly.
> That's a materially stronger guarantee than "we trained everyone not to do that."

## Other Policy Types: Tag, Backup, and AI Services Opt-Out

Organizations supports three more policy types beyond SCPs and RCPs, each governing a narrower, specific
concern:

- **Tag policies** enforce a consistent tagging schema (allowed tag keys, allowed values per key, which
  resource types must carry a given tag) across every account, so cost allocation and automated governance
  tooling downstream can actually rely on tags being present and well-formed instead of hoping every engineer
  remembered.
- **Backup policies** centrally assign AWS Backup plans to accounts and OUs from the management account,
  so "every production account gets nightly backups with a 35-day retention" is an organization-wide policy
  statement instead of a per-account setup task someone has to remember to repeat.
- **AI services opt-out policies** control whether AWS AI services (like Amazon Rekognition or Comprehend) are
  allowed to use your content to improve their underlying models, enforced centrally rather than trusting every
  account owner to configure it correctly.

## Consolidated Billing and Cost Allocation

Every member account's usage rolls up into the management account's single invoice. Two effects matter
operationally: **volume pricing tiers and Reserved Instance/Savings Plans discounts are computed across the
combined usage of every linked account**, so a large organization gets pricing tiers no single account could
reach alone, and **each account still gets its own itemized Cost Explorer/Cost and Usage Report view**, so
consolidation doesn't mean losing per-team visibility.

## Delegated Administration

**Delegated administration lets the management account hand off day-to-day administration of a specific
AWS service to a chosen member account, without giving that account management-account access to everything
else.** This is how a real security or platform team operates in practice: the team that manages AWS Config
rules, GuardDuty findings, or Security Hub across every account works out of a dedicated **security-audit**
member account, registered as the delegated administrator for those services, while the actual management
account stays locked down to a tiny handful of people who almost never log into it.

```mermaid
sequenceDiagram
    participant Mgmt as Management account
    participant Audit as security-audit account<br/>(delegated administrator)
    participant Member as Member account

    Mgmt->>Mgmt: RegisterDelegatedAdministrator(Audit, "config.amazonaws.com")
    Audit->>Member: Create org-wide Config rule / conformance pack
    Member-->>Audit: Config evaluations flow back
    Note over Mgmt,Audit: Management account no longer<br/>needs day-to-day access for this service
```

*Delegated administration moves routine operational work out of the management account and into a
purpose-built account, without widening who can touch the organization itself.*

## Trusted Access for AWS Services

**Trusted access is the underlying mechanism that lets an AWS service reach into every member account from
one place at all.** Before a service like AWS Config, GuardDuty, or Control Tower can operate
organization-wide, the management account must explicitly enable trusted access for that service
(`EnableAWSServiceAccess`). This is a deliberate, auditable, per-service opt-in, not an implicit side effect
of creating the organization, precisely so that "which services can act across every account in my
organization" stays something you can list and review, not something that silently grows over time.

## How SCP Evaluation Actually Works

An SCP attached anywhere in an account's inheritance chain, root, every OU between the root and the account,
and the account itself, all apply simultaneously. The effective SCP boundary for an account is the
**intersection** of every SCP in that chain, not the union. A permissive SCP at the root does nothing to
override a stricter SCP three OU levels down.

```mermaid
flowchart TD
    req["IAM principal makes a request"]
    scpRoot{"Allowed by root's SCP?"}
    scpOU{"Allowed by every OU's SCP<br/>on the path to this account?"}
    scpAcct{"Allowed by the account's own<br/>directly attached SCP?"}
    iamCheck{"Allowed by the principal's<br/>own IAM policy?"}
    allow["Request allowed"]
    deny["Request denied"]

    req --> scpRoot
    scpRoot -- No --> deny
    scpRoot -- Yes --> scpOU
    scpOU -- No --> deny
    scpOU -- Yes --> scpAcct
    scpAcct -- No --> deny
    scpAcct -- Yes --> iamCheck
    iamCheck -- No --> deny
    iamCheck -- Yes --> allow

    class allow ok
    class deny crit
    class scpRoot,scpOU,scpAcct,iamCheck info

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*Every SCP on the path from the root to the account must allow a request, and the principal's own IAM policy
must also allow it, before AWS grants the request. Any one denial anywhere in the chain wins.*

> [!WARNING]
> The most common mistake engineers make moving from single-account to multi-account thinking: assuming an
> `Allow` in an SCP grants a permission the way an `Allow` in an IAM policy does. It doesn't. An SCP `Allow`
> statement only ever means "this is inside the ceiling"; something still has to grant the permission on the
> IAM side. A blank SCP with no statements at all (never actually valid, but conceptually) would deny
> everything, not allow everything; that's why every new organization starts with an explicit `FullAWSAccess`
> `Allow *` SCP already attached at the root, so nothing breaks until you deliberately narrow it.

## Moving Accounts and Changing OU Structure

**An account's SCP exposure changes the moment you move it to a different OU, immediately and without any
separate deployment step.** Moving `northwind-analytics-dev` from the Sandbox OU into the Workloads OU
instantly puts every SCP attached to Workloads (and every OU above it) into effect for that account, and
lifts every SCP that only applied to Sandbox. This is powerful (reorganizing governance is a single API call,
`MoveAccount`, not a redeploy) and dangerous in the same breath: an accidental move can silently tighten or
loosen an account's effective permission ceiling with no code review catching it unless your OU structure
itself is managed as code and reviewed like any other infrastructure change.

> [!TIP]
> **Best Practice**: manage your OU tree and SCP attachments as Terraform or CloudFormation, the same way you
> would manage IAM policy, specifically so a `MoveAccount` is a reviewable pull request instead of a
> click that happened in a meeting. See this service group's `terraform-multi-account-guardrails/` and
> `cloudformation-multi-account-guardrails/` examples for exactly that pattern.

## Testing SCPs Safely Before Rollout

Because an SCP can lock legitimate work out of an account the instant you attach it, never attach a new or
modified SCP directly to a production OU as your first test. The rollout pattern real platform teams use:

1. **Author the policy and validate its JSON** with `organizations:ValidatePolicy` before creating it, and
   read it against the [IAM policy grammar](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_grammar.html)
   the same way you would an IAM policy; SCPs use the identical `Version`/`Statement`/`Effect`/`Action`/
   `Resource`/`Condition` shape.
2. **Attach it to a single, low-risk account first**, ideally a Sandbox-OU account or a dedicated
   SCP-testing account nobody depends on, and exercise the exact workflows the policy is meant to affect.
3. **Use the IAM Policy Simulator** (or the `iam:SimulatePrincipalPolicy` API) scoped to a principal in that
   test account to check specific actions against the combined effect of IAM policy and every attached SCP
   before you roll the policy out further.
4. **Attach to the target OU last**, once you've confirmed the policy blocks exactly what it's meant to block
   and nothing else, and keep a documented rollback (`DetachPolicy`) ready in case something unexpected breaks.

> [!CAUTION]
> A region-restriction SCP is the single easiest SCP to accidentally lock yourself out with, because so many
> AWS console and CLI operations quietly touch a global or `us-east-1`-only endpoint (IAM, CloudFront, Route
> 53, and the SCP evaluation itself included). Always carve out the always-global services explicitly with a
> `NotAction`/`Condition` exception, and test the exact CLI/console workflow you rely on daily against the
> policy before attaching it anywhere that matters.

## IAM: What Organizations Needs to Do Its Job

Enabling and administering AWS Organizations from the management account needs, at minimum:
`organizations:CreateOrganization`, `organizations:CreateOrganizationalUnit`,
`organizations:CreatePolicy`/`AttachPolicy`/`DetachPolicy`, `organizations:DescribeOrganization`,
`organizations:ListAccounts`, and `organizations:EnableAWSServiceAccess` for trusted-access setup. AWS
publishes the managed policy `AWSOrganizationsFullAccess` for full administration and
`AWSOrganizationsReadOnlyAccess` for audit/reporting roles; in a real landing zone, scope a dedicated IAM role
to exactly the Organizations actions a platform team needs rather than handing out the full-access managed
policy by default:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Sid": "PlatformTeamOrgGovernance",
      "Effect": "Allow",
      "Action": [
        "organizations:CreateOrganizationalUnit",
        "organizations:CreatePolicy",
        "organizations:UpdatePolicy",
        "organizations:AttachPolicy",
        "organizations:DetachPolicy",
        "organizations:MoveAccount",
        "organizations:DescribeOrganization",
        "organizations:DescribePolicy",
        "organizations:ListAccounts",
        "organizations:ListOrganizationalUnitsForParent",
        "organizations:ListPoliciesForTarget"
      ],
      "Resource": "*"
    }
  ]
}
```

Notably absent from this scoped policy: `organizations:CreateAccount`, `organizations:CloseAccount`, and
`organizations:LeaveOrganization`. In most real landing zones, account lifecycle actions are deliberately
separated from day-to-day policy administration and reserved for a smaller, more tightly controlled role (or
routed through Control Tower's Account Factory, see [`TUTORIAL-control-tower.md`](TUTORIAL-control-tower.md)),
since creating or closing an account has real financial and data-retention consequences that attaching an SCP
does not.

## AWS Organizations vs. IAM vs. AWS Control Tower vs. AWS Config

| | Scope | What it governs | When you reach for it |
|---|---|---|---|
| **AWS Organizations** | Across accounts | The account tree itself: which accounts exist, how they're grouped, the permission ceiling (SCPs/RCPs) every account operates under | You need more than one AWS account and a way to govern them as one estate |
| **IAM** | Within one account | Who (which principal) can do what, within whatever ceiling Organizations has set | Every account, always; IAM is the floor, Organizations is the ceiling |
| **AWS Control Tower** | Across accounts | Automates *standing up* an Organizations-based landing zone with guardrails, account factory, and a dashboard, so you don't hand-assemble every OU/SCP yourself | You want the opinionated, AWS-managed version of the multi-account pattern this document describes; see [`TUTORIAL-control-tower.md`](TUTORIAL-control-tower.md) |
| **AWS Config** | Within or across accounts | Continuous configuration compliance for resources *inside* accounts, aggregatable across the whole organization | You need to know the actual, current state of resources, not just the permission ceiling around them; see [`../config/TUTORIAL.md`](../config/TUTORIAL.md) |

## What It Costs

**AWS Organizations itself is free.** There's no charge for creating an organization, OUs, or attaching SCPs,
RCPs, tag policies, backup policies, or AI opt-out policies. The cost implications of Organizations are
entirely indirect: consolidated billing can *lower* your effective cost through combined volume pricing tiers
and shared Reserved Instance/Savings Plan discounts, and every member account still pays for whatever AWS
resources it actually runs, exactly as it would as a standalone account.

## Common Mistakes

| Mistake | Why it hurts | Fix |
|---|---|---|
| Running real workloads in the management account | Every credential that can touch the management account can, transitively, threaten the whole organization | Keep the management account empty; run workloads only in member accounts |
| One OU per team instead of per risk-profile | SCPs end up copy-pasted across near-identical OUs, drifting out of sync over time | Group OUs by required controls (production/non-production, regulated/not), not org chart |
| Writing an SCP that also blocks the management account's own emergency access | An overly broad `Deny *` with too few exceptions can lock administrators out of their own remediation path | Always test a new SCP against a low-risk OU first, and keep at least one break-glass path that isn't itself subject to the new SCP |
| Assuming SCPs alone are enough | SCPs cap principals; they don't stop a misconfigured public S3 bucket reachable by *anyone's* principal | Pair SCPs with RCPs (for the five services that support them) and with AWS Config rules for actual resource-state compliance |
| Forgetting SCPs don't apply to the management account | A guardrail written assuming "this protects the whole org" silently has a gap exactly where the biggest blast radius lives | Protect the management account with strict IAM and minimal human access instead of relying on SCPs there |

## Where to Practice

This service group ships one built pattern so far, covering the four SCP guardrails from this document
(deny leaving the organization, deny disabling CloudTrail, region restriction, root user lockdown), through
whichever tool you want to build the muscle memory with:

| # | Pattern | Status |
|---|---|---|
| 1 | Multi-account guardrails with OUs + SCPs (this document's core scenario) | ✅ built, see [`../README.md`](README.md) |
| 2 | Resource control policies (S3/STS/KMS/Secrets Manager/SQS resource-side guardrails) | ⏳ planned |
| 3 | Tag policies for org-wide cost-allocation enforcement | ⏳ planned |
| 4 | Delegated administration handoff to a security-audit account | ⏳ planned |
| 5 | AWS Control Tower landing zone setup and guardrail enablement | ⏳ planned, see [`TUTORIAL-control-tower.md`](TUTORIAL-control-tower.md)'s own roadmap |

See [`README.md`](README.md) for the four practice-mode examples (Console, CLI, Terraform, CloudFormation)
covering pattern 1.

## Further Reading

- [AWS Organizations User Guide: What Is AWS Organizations?](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_introduction.html)
- [AWS Organizations User Guide: Service Control Policies](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_scps.html)
- [AWS Organizations User Guide: Resource Control Policies](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_rcps.html)
- [AWS Well-Architected: Organizing Your AWS Environment Using Multiple Accounts](https://docs.aws.amazon.com/whitepapers/latest/organizing-your-aws-environment/organizing-your-aws-environment.html)
- [AWS Security Blog: How to use service control policies to set permission guardrails](https://aws.amazon.com/blogs/security/how-to-use-service-control-policies-to-set-permission-guardrails-across-accounts-in-your-aws-organization)
- [AWS What's New, July 2026: account-departure security controls applied by default](https://aws.amazon.com/about-aws/whats-new/2026/07/aws-organizations-security-controls-new-orgs-console/)
- [The Register: Code Spaces destroyed by "security incident"](https://www.theregister.com/2014/06/18/code_spaces_destroyed/)
- [CSO Online: Code Spaces forced to close its doors after security incident](https://www.csoonline.com/article/547518/disaster-recovery-code-spaces-forced-to-close-its-doors-after-security-incident.html)
