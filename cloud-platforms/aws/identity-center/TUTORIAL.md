# AWS IAM Identity Center: Centralized Workforce Access

## Table of Contents

- [🎯 What You'll Learn](#-what-youll-learn)
- [Why This Matters](#why-this-matters)
- [What AWS IAM Identity Center Actually Is](#what-aws-iam-identity-center-actually-is)
- [Identity Sources](#identity-sources)
- [Users and Groups](#users-and-groups)
- [Permission Sets: the Reusable Access Template](#permission-sets-the-reusable-access-template)
- [Account Assignments: Wiring a Principal to an Account](#account-assignments-wiring-a-principal-to-an-account)
- [How Sign-In Actually Works](#how-sign-in-actually-works)
- [CLI and Programmatic Access via Identity Center](#cli-and-programmatic-access-via-identity-center)
- [Application Assignments: Beyond AWS Accounts](#application-assignments-beyond-aws-accounts)
- [Attribute-Based Access Control (ABAC)](#attribute-based-access-control-abac)
- [Trusted Identity Propagation](#trusted-identity-propagation)
- [Multi-Region and Multi-Instance Considerations](#multi-region-and-multi-instance-considerations)
- [Session Management and MFA](#session-management-and-mfa)
- [Delegated Administration](#delegated-administration)
- [Auditing Identity Center Activity](#auditing-identity-center-activity)
- [IAM: What Identity Center Needs to Do Its Job](#iam-what-identity-center-needs-to-do-its-job)
- [AWS IAM Identity Center vs. IAM Users vs. IAM Roles vs. Federation](#aws-iam-identity-center-vs-iam-users-vs-iam-roles-vs-federation)
- [What It Costs](#what-it-costs)
- [Common Mistakes](#common-mistakes)
- [Where to Practice](#where-to-practice)
- [Further Reading](#further-reading)

## 🎯 What You'll Learn

- What AWS IAM Identity Center is, why AWS renamed it from "AWS SSO," and why AWS now recommends it as the
  default way humans access AWS accounts, replacing per-account IAM users almost entirely.
- Identity sources: the Identity Center directory, Active Directory, and external identity providers, and how
  the choice determines where users and groups actually live.
- **Permission sets**, the reusable access templates that generate real IAM roles behind the scenes in every
  account they're assigned to.
- How an **account assignment** wires a specific user or group, a specific permission set, and a specific AWS
  account together, and what actually happens in that account when you create one.
- How CLI and SDK access through Identity Center (`aws sso login`) eliminates the long-lived access keys that
  show up in nearly every major credential-leak breach.
- Attribute-based access control (ABAC) with Identity Center, and how it scales access management past the
  point where permission-set-per-role stops being manageable.
- Trusted identity propagation, the mechanism that lets a downstream AWS service know *which human* made a
  request, not just which IAM role.

## Why This Matters

> [!IMPORTANT]
> Long-lived AWS access keys, the kind an IAM user has, are one of the most consistently exploited weaknesses
> in cloud security, not because any single leak is catastrophic on its own, but because of how often it
> happens and how long a leaked key stays valid until someone notices. A 2022 GitGuardian study found that,
> on average, **every 10,000 Git commits leak 84 AWS access keys**. GitGuardian's own 2025 report found
> **23.77 million new secrets leaked on GitHub in 2024 alone**, a 25% increase year over year. Identity-related
> breaches now cost organizations an average of **$4.44 million** globally. AWS's own current security
> guidance is unambiguous about the fix: **use IAM Identity Center federated with a central identity provider
> for human access, and avoid IAM users entirely.**
> Sources: [GitGuardian State of Secrets Sprawl](https://www.gitguardian.com/), industry credential-leak
> reporting summarized in
> [LearnCloud.pro: Stop Using Long-Term Credentials](https://learncloud.pro/iam-long-term-credentials).

The mechanism behind that guidance is simple once you see it: an IAM user's access key is a long-lived secret
that has to live *somewhere* (a laptop, a CI pipeline, a config file), and every one of those places is a
place it can leak from. An IAM Identity Center sign-in produces short-lived, automatically-expiring
credentials instead, so even a worst-case leak has a small, bounded window before it stops working on its own,
without anyone having to notice and rotate anything. Multiply that by every engineer, in every account, and
the difference between "one company-wide identity system with short-lived credentials" and "a long-lived
access key per person per account" is the difference between a governable estate and a sprawling liability.

> [!NOTE]
> This document continues using **northwind-analytics** as its running example, the same fictional company
> used throughout this repo's other AWS Config and Organizations demos. Picture northwind-analytics having
> grown to the point where its platform team has been manually creating IAM users with access keys in each of
> its `dev` and `prod` accounts, exactly the pattern this document argues against, and is now migrating to
> IAM Identity Center as the single place workforce access is granted and revoked.

## What AWS IAM Identity Center Actually Is

**AWS IAM Identity Center centrally manages single sign-on (SSO) access to every AWS account and
Identity-Center-integrated application in your organization, from one place.** Where AWS Organizations (see
[`../organizations/TUTORIAL.md`](../organizations/TUTORIAL.md)) governs the account tree itself and IAM
governs permissions inside a single account, Identity Center answers a different question: **which human gets
to sign in where, with what access, and for how long.**

```mermaid
flowchart TD
    idsrc["Identity source<br/>(who your users/groups actually are)"]
    idc["IAM Identity Center"]
    ps["Permission sets<br/>(reusable access templates)"]
    assign["Account assignments<br/>(user/group + permission set + account)"]
    role["Generated IAM role<br/>in the target account"]
    apps["SAML/OIDC application assignments<br/>(beyond AWS accounts)"]

    idsrc --> idc
    idc --> ps
    idc --> assign
    ps --> assign
    assign --> role
    idc --> apps

    class idsrc info
    class idc accent
    class ps warn
    class assign alt
    class role ok
    class apps muted

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*Identity Center sits between "who your users actually are" (the identity source) and "what they can touch"
(a real IAM role, generated per account, per assignment). Nothing here replaces IAM; Identity Center generates
and manages IAM roles on your behalf.*

## Identity Sources

**The identity source is where user and group identities actually live and get authenticated; Identity Center
supports exactly three.** Choosing one is the first, most consequential decision in setting Identity Center up,
since every later concept (users, groups, MFA enforcement) depends on it:

| Identity source | Where users/groups live | When to choose it |
|---|---|---|
| **Identity Center directory** | Built into Identity Center itself; the default | Smaller organizations, or a starting point before connecting a real corporate directory |
| **AWS Managed Microsoft AD**, or a **self-managed Active Directory** connected via AD Connector | Your existing Active Directory | Organizations that already run AD for corporate identity and want AWS access managed from the same source of truth |
| **External identity provider (IdP)** via SAML 2.0 (Okta, Microsoft Entra ID/Azure AD, Ping, Google Workspace, and others) | Your existing IdP | Organizations with an established SSO/IdP already governing every other application; AWS access becomes one more app the IdP federates into |

> [!TIP]
> **Best Practice**: connect an external identity provider rather than using the built-in Identity Center
> directory whenever your organization already has one. This means a departing employee's access to every AWS
> account is revoked the instant their IdP account is disabled, the same action that already cuts off every
> other corporate application, instead of being a separate manual step someone in the platform team has to
> remember.

## Users and Groups

Users and groups themselves work the way you'd expect from any directory: a user is a person, a group is a
named collection of users. What matters operationally is that **you assign access to groups, not individual
users**, wherever possible. northwind-analytics' migration example, later in this document and in the
practice-mode examples, creates a `PlatformEngineers` group rather than assigning a permission set to each
engineer by name, so onboarding a new platform engineer is "add them to the group" instead of "recreate their
entire access grant from scratch."

## Permission Sets: the Reusable Access Template

**A permission set is a named, reusable template of IAM policy, stored once in Identity Center, that generates
a real IAM role in every AWS account it's assigned to.** This is the single most important mechanism to
understand: a permission set is not itself a role. When you assign a permission set to a group for a specific
account, Identity Center provisions an actual IAM role in that account (visible in the IAM console as
`AWSReservedSSO_<permission-set-name>_<hash>`), attaches the policies the permission set specifies, and sets up
the trust relationship that lets Identity Center's sign-in flow assume it.

```mermaid
flowchart LR
    ps["Permission set<br/>'PlatformEngineerAccess'<br/>(defined once in Identity Center)"]
    acctDev["northwind-analytics-dev"]
    acctProd["northwind-analytics-prod"]
    roleDev["AWSReservedSSO_PlatformEngineerAccess_xxxx<br/>(generated IAM role, dev account)"]
    roleProd["AWSReservedSSO_PlatformEngineerAccess_yyyy<br/>(generated IAM role, prod account)"]

    ps -->|assigned to dev| acctDev --> roleDev
    ps -->|assigned to prod, with a<br/>different policy attached| acctProd --> roleProd

    class ps accent
    class acctDev,acctProd info
    class roleDev,roleProd ok

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*The same permission set, assigned to two different accounts, generates two independent IAM roles, one per
account. Updating the permission set's policy updates every generated role automatically, the mechanism that
makes centralized access management actually centralized.*

A permission set carries:

- **Managed policies**: AWS managed policies attached by ARN (`ReadOnlyAccess`, `PowerUserAccess`, and so on).
- **Customer-managed policy references**: a policy that must already exist, by name, in every target account.
- **An inline policy**: JSON defined directly on the permission set, for access that doesn't map to an
  existing managed policy.
- **A permissions boundary**: an optional IAM permissions boundary applied to the generated role, capping what
  even a broad inline/managed policy combination can ultimately grant.
- **Session duration**: how long a credential issued through this permission set stays valid before requiring
  re-authentication (from 1 hour up to 12 hours).

> [!TIP]
> **Best Practice**: never reach for `AdministratorAccess` as a permission set's "simple" starting point.
> Scope every permission set to exactly what the role needs, the same least-privilege discipline
> [`.claude/rules/aws-handson.md`](../../../.claude/rules/aws-handson.md) requires throughout this repo. This
> service group's hands-on pattern builds a `PlatformEngineerAccess` permission set scoped to specific
> services, explicitly avoiding the tempting-but-wrong `AdministratorAccess` shortcut.

## Account Assignments: Wiring a Principal to an Account

**An account assignment is the object that actually connects a principal (a user or a group), a permission
set, and a target AWS account.** Nothing grants access until an assignment exists; creating a permission set
alone provisions nothing anywhere. Creating the assignment is what triggers Identity Center to provision (or
update) the generated IAM role in the target account.

Two properties matter when reading or scripting an assignment: `PrincipalType` (`USER` or `GROUP`, almost
always `GROUP` in real practice per the earlier group-not-user guidance) and `TargetType` (`AWS_ACCOUNT`,
since Identity Center account assignments always target one account at a time, even though you can loop the
same assignment across many accounts programmatically).

## The Identity Model, End to End

Every concept covered so far fits into one relationship model. Seeing it as a single diagram makes the
"nothing grants access until an assignment exists" rule from the previous section concrete:

```mermaid
erDiagram
    IDENTITY_SOURCE:::info ||--o{ USER:::alt : contains
    IDENTITY_SOURCE ||--o{ GROUP:::accent : contains
    GROUP ||--o{ USER : "has members"
    GROUP ||--o{ ACCOUNT_ASSIGNMENT:::warn : "principal of"
    USER ||--o{ ACCOUNT_ASSIGNMENT : "principal of"
    PERMISSION_SET:::rose ||--o{ ACCOUNT_ASSIGNMENT : "template for"
    AWS_ACCOUNT:::info ||--o{ ACCOUNT_ASSIGNMENT : "target of"
    ACCOUNT_ASSIGNMENT ||--|| GENERATED_IAM_ROLE:::ok : provisions

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
```

*A user or group only gains access to an account once all three sides of an account assignment (principal,
permission set, account) exist together; a permission set or a group with no assignment grants nothing on its
own.*

## Provisioning and Reprovisioning in Practice

Creating a permission set does not, by itself, create anything inside a target account. **Provisioning** is
the explicit (or, when created through an account assignment, automatic) step that actually creates or updates
the generated IAM role in a specific account:

```bash
aws sso-admin provision-permission-set \
  --instance-arn arn:aws:sso:::instance/ssoins-example1111111 \
  --permission-set-arn arn:aws:sso:::permissionSet/ssoins-example1111111/ps-example2222222 \
  --target-id 111111111111 \
  --target-type AWS_ACCOUNT
```

> [!WARNING]
> Editing a permission set's policy (adding a managed policy, changing the inline policy) does **not**
> automatically propagate to every account it's already assigned to. You (or your automation) must
> re-provision it, per account, after every change, or engineers keep operating under the old, stale policy
> until someone happens to trigger a re-provision. This is the single most common cause of "I updated the
> permission set but nothing changed" confusion; see this service group's hands-on examples for exactly where
> this step fits in a real workflow.

## Enterprise Adoption Signals

A few concrete signals worth carrying into how you evaluate Identity Center for your own organization: **fast-
growing engineering organizations** adopt it primarily to stop the sprawl of per-account IAM users each new
hire and each new AWS account used to require; **regulated industries** lean on its centralized audit trail
(every sign-in and assignment change, one place, per "Auditing Identity Center Activity" below) to satisfy
access-review requirements that are far harder to demonstrate across dozens of independently-managed IAM
user stores; and **organizations already running Control Tower** (see
[`../organizations/TUTORIAL-control-tower.md`](../organizations/TUTORIAL-control-tower.md)) get Identity
Center enabled automatically as part of the landing zone, since Control Tower treats it as the default
access-management layer for every account it provisions.

## How Sign-In Actually Works

```mermaid
sequenceDiagram
    participant User as Engineer
    participant IdC as IAM Identity Center
    participant Portal as AWS access portal
    participant STS as AWS STS (in target account)
    participant Account as northwind-analytics-dev

    User->>IdC: Authenticate (via identity source / IdP)
    IdC-->>User: Signed in; AWS access portal shows accounts + permission sets available
    User->>Portal: Select account + permission set
    Portal->>STS: AssumeRole into the generated IAM role
    STS-->>User: Short-lived credentials (expire per the permission set's session duration)
    User->>Account: Access AWS resources with those credentials
```

*Every sign-in ends in a short-lived STS credential, never a long-lived access key, expiring automatically per
the permission set's configured session duration.*

## CLI and Programmatic Access via Identity Center

**`aws configure sso` (or manually editing `~/.aws/config`) sets up a CLI profile backed by Identity Center,
and `aws sso login` starts a browser-based sign-in that populates short-lived credentials for that profile
automatically.** This is the direct, practical fix for the exact failure mode from "Why This Matters": an
engineer never generates or stores a long-lived access key at all, and a credential that leaks (say, in a
misplaced log file) is only ever a short-lived STS token that expires on its own, typically within hours.

```ini
# ~/.aws/config
[profile northwind-dev-platform]
sso_session = northwind-analytics
sso_account_id = 111111111111
sso_role_name = PlatformEngineerAccess
region = us-east-1

[sso-session northwind-analytics]
sso_start_url = https://northwind-analytics.awsapps.com/start
sso_region = us-east-1
sso_registration_scopes = sso:account:access
```

```bash
aws sso login --profile northwind-dev-platform
aws sts get-caller-identity --profile northwind-dev-platform
```

## Application Assignments: Beyond AWS Accounts

Identity Center isn't limited to AWS accounts. It can also act as the SAML 2.0 or OIDC identity provider for
**Identity Center-integrated applications** (a growing catalog of third-party SaaS applications AWS
maintains pre-built integrations for) and for **custom SAML applications** you register yourself. This is
what lets an organization use Identity Center as one company-wide SSO portal covering both AWS accounts and
everyday SaaS tools, rather than running a separate SSO product solely for AWS.

## Attribute-Based Access Control (ABAC)

**ABAC assigns access based on user attributes (department, cost center, project tag) evaluated inside the
permission set's policy at request time, rather than requiring a distinct permission-set-to-account assignment
for every combination of team and resource.** Identity Center passes attributes from the identity source
through as session tags, which an ABAC-aware IAM policy can then reference with conditions like
`aws:PrincipalTag/department`.

> [!TIP]
> **Best Practice**: reach for ABAC once the number of distinct permission-set/account combinations you'd
> otherwise need starts multiplying faster than your team can maintain (a common inflection point: more than a
> handful of teams, each needing access scoped to only their own tagged resources across many accounts). Below
> that scale, explicit permission sets and account assignments (this document's core pattern, and the one the
> hands-on examples build) are simpler to reason about and audit.

```mermaid
quadrantChart
    title Number of teams/accounts vs. management approach
    x-axis Few teams/accounts --> Many teams/accounts
    y-axis Simple to reason about --> Hard to reason about
    quadrant-1 Many combinations, still simple: ABAC territory
    quadrant-2 Few combinations, simple: explicit assignments fit fine
    quadrant-3 Few combinations, needlessly complex
    quadrant-4 Many combinations, unmanaged explicit assignments
    "Explicit permission sets + assignments":::ok: [0.25, 0.3]
    "ABAC with session tags":::info: [0.75, 0.35]
    "Explicit assignments stretched too far":::crit: [0.8, 0.85]

    classDef ok color: #1f8a4c
    classDef info color: #1d6fb8
    classDef crit color: #b3261e
```

*Explicit account assignments stay simple and auditable up to a point; past that point (many teams, many
accounts, each needing narrowly-scoped access to only their own resources), the same explicit-assignment
model becomes an unmanageable combinatorial sprawl, which is exactly the point ABAC exists to solve.*

## Periodic Access Reviews

**A permission set that was correctly scoped on the day it was created can still be wrong six months later**,
once the role's actual responsibilities have drifted. Real platform and security teams pair Identity Center
with a recurring review cycle: `aws sso-admin list-account-assignments` (or the console's own assignment view)
to enumerate who has access to what, cross-referenced against IAM Access Analyzer's unused-access findings to
flag permissions nobody has actually exercised in the review window, and a documented decision (keep, narrow,
or revoke) for every assignment that shows up in that report.

> [!TIP]
> **Best Practice**: schedule access reviews on a fixed cadence (quarterly is common) rather than only ad hoc
> after an incident. The centralization Identity Center provides is what makes a review like this tractable at
> all: one `list-account-assignments` call per instance, instead of auditing IAM users account by account.

## Trusted Identity Propagation

**Trusted identity propagation lets a downstream AWS service (Amazon Redshift, AWS Lake Formation, Amazon
QuickSight, and a growing list of others) know exactly which human made a request, not just which IAM role
they assumed to make it.** Without it, once a user assumes a shared permission-set-generated role, every
downstream service sees the same role identity for every user who assumed it; trusted identity propagation
carries the original user's identity through the call chain, so a service can apply per-user data permissions
and audit logging even though the IAM-level credential is shared.

## Multi-Region and Multi-Instance Considerations

**An IAM Identity Center instance is enabled once per AWS Organization (the "organization instance," in the
management account) or, for a standalone account not managed by Organizations, once per account (via `aws
sso-admin create-instance`, an actual CLI-scriptable operation, unlike Control Tower's landing zone).** Every
Identity Center instance lives in one home Region, but account assignments and permission sets it manages
apply across every Region in the target accounts; Identity Center itself is not something you enable
separately per Region.

## Session Management and MFA

Every permission set's session duration (1 to 12 hours) bounds how long a signed-in session's credentials
remain valid before requiring re-authentication. Identity Center also supports enforcing MFA at sign-in,
either through the identity source's own MFA (when federating through an external IdP that already requires
it) or through Identity Center's own built-in MFA registration for accounts using the Identity Center
directory.

> [!WARNING]
> A long permission-set session duration is a real tradeoff, not just a convenience setting. A 12-hour session
> issued to a compromised laptop is a 12-hour window of valid credentials for an attacker, compared to a
> 1-hour session. Scope session duration to what the role's actual workflow needs, not to the maximum simply
> because it's available.

## Delegated Administration

Like AWS Organizations itself, Identity Center supports **delegated administration**: registering a member
account (typically the same security-audit account used for AWS Config and Organizations delegated
administration, see [`../organizations/TUTORIAL.md`](../organizations/TUTORIAL.md#delegated-administration))
as the account that manages permission sets and account assignments day to day, without granting that team
standing access to the management account itself.

## Auditing Identity Center Activity

Every Identity Center sign-in, permission set change, and account assignment change is recorded to AWS
CloudTrail as a management event, in whichever account the Identity Center instance itself lives in
(the management account, for an organization instance). Pairing this with the org-wide CloudTrail trail from
[`../organizations/TUTORIAL-control-tower.md`](../organizations/TUTORIAL-control-tower.md)'s Log Archive
account gives a security team one durable, tamper-resistant record of exactly who signed in as what, when,
across the whole organization.

## IAM: What Identity Center Needs to Do Its Job

Administering Identity Center (creating permission sets, account assignments, and managing users/groups in the
Identity Center directory) needs, at minimum: `sso:CreatePermissionSet`, `sso:PutInlinePolicyToPermissionSet`,
`sso:AttachManagedPolicyToPermissionSet`, `sso:CreateAccountAssignment`/`DeleteAccountAssignment`,
`sso:ProvisionPermissionSet`, `identitystore:CreateGroup`/`CreateGroupMembership`, and
`sso:ListInstances`/`DescribeInstance`. AWS publishes `AWSSSOMasterAccountAdministrator` and
`AWSSSOReadOnly` managed policies; as with every other service in this repo, scope a dedicated role to exactly
what a platform team's Identity Center workflow needs rather than defaulting to the broad managed policy.

## AWS IAM Identity Center vs. IAM Users vs. IAM Roles vs. Federation

| | Credential lifetime | Where it's managed | When to use it |
|---|---|---|---|
| **IAM Identity Center** | Short-lived (session-duration bounded, via STS) | Centrally, once, across every account | The default for human access to AWS accounts; AWS's current recommendation |
| **IAM users with access keys** | Long-lived until manually rotated | Per account, per user | Legacy pattern this document argues against for human access; still occasionally necessary for specific service accounts that can't use a role, though even those are increasingly replaced by IAM roles for workloads |
| **IAM roles (assumed directly, without Identity Center)** | Short-lived (STS) | Per account | Cross-account access for automation/service-to-service calls, or human access in organizations not yet using Identity Center |
| **Direct SAML federation (no Identity Center)** | Short-lived (STS) | Per account, per IdP integration | Legacy pattern from before Identity Center existed; Identity Center is now the AWS-recommended way to achieve the same outcome centrally instead of per account |

## What It Costs

**AWS IAM Identity Center itself is free.** There's no charge for the service, for permission sets, for
account assignments, or for sign-ins. The cost implications are entirely about what a signed-in session then
does inside an account: ordinary usage-based charges for whatever AWS resources the assumed role's permissions
allow it to touch, identical to what those resources would cost accessed any other way.

## Common Mistakes

| Mistake | Why it hurts | Fix |
|---|---|---|
| Assigning `AdministratorAccess` as the default "simple" permission set | The single most common way a compromised or over-scoped session becomes a full-account incident | Scope every permission set to exactly what the role's workflow needs |
| Assigning permission sets to individual users instead of groups | Every access change becomes a per-person, easy-to-forget manual task | Assign to groups; manage membership, not per-user assignments |
| Using the built-in Identity Center directory when a corporate IdP already exists | A departing employee's AWS access isn't automatically revoked when their real corporate account is disabled | Connect the existing IdP as the identity source instead |
| Setting every permission set's session duration to the 12-hour maximum | Unnecessarily widens the window a leaked credential stays valid | Scope session duration to the actual workflow, shorter by default |
| Forgetting that updating a permission set's policy requires re-provisioning to propagate | The generated IAM role in each account doesn't update until Identity Center re-provisions it | Run (or automate) `sso-admin provision-permission-set` after every permission set change, targeting every account it's assigned to |

## Where to Practice

This service group ships one built pattern so far: creating a scoped permission set and assigning it to a
group for a specific account, through whichever tool you want to build the muscle memory with.

| # | Pattern | Status |
|---|---|---|
| 1 | Centralized permission sets + account assignments (this document's core scenario) | ✅ built, see [`README.md`](README.md) |
| 2 | Attribute-based access control (ABAC) with session tags | ⏳ planned |
| 3 | Connecting an external identity provider (SAML federation) as the identity source | ⏳ planned |
| 4 | Delegated administration handoff to a security-audit account | ⏳ planned |
| 5 | Trusted identity propagation with a downstream analytics service | ⏳ planned |

## Summary

The whole system compresses to one operational habit worth internalizing: **access lives in Identity Center,
not in the account.** A permission set defines what a role can do, once; an account assignment says who gets
it and where; the IAM role Identity Center generates in each target account is a byproduct you rarely touch
directly. Once that mental model is in place, the rest, groups over users, short-lived credentials over access
keys, re-provisioning after every policy change, follows naturally as the mechanics of keeping that one source
of truth accurate across every account northwind-analytics (or your own organization) runs.

## Further Reading

- [AWS IAM Identity Center User Guide: What Is IAM Identity Center?](https://docs.aws.amazon.com/singlesignon/latest/userguide/what-is.html)
- [AWS IAM Identity Center User Guide: Manage Permission Sets](https://docs.aws.amazon.com/singlesignon/latest/userguide/permissionsets.html)
- [AWS IAM Identity Center User Guide: Identity Sources](https://docs.aws.amazon.com/singlesignon/latest/userguide/identity-source.html)
- [AWS CLI User Guide: Configuring IAM Identity Center Authentication](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html)
- [AWS Security Blog: Manage permission sets and account assignments with a CI/CD pipeline](https://aws.amazon.com/blogs/infrastructure-and-automation/manage-permission-sets-and-account-assignments-in-aws-iam-identity-center-with-a-ci-cd-pipeline/)
- [AWS::SSO::PermissionSet CloudFormation Resource](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-sso-permissionset.html)
- [AWS::SSO::Assignment CloudFormation Resource](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-sso-assignment.html)
