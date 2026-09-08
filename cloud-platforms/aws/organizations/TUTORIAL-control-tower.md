# AWS Control Tower: Automated Landing Zones

**Part 2 of 2** for this service group. [`TUTORIAL.md`](TUTORIAL.md) (part 1) covers AWS Organizations
itself, the account tree, OUs, and policy types. This part covers **AWS Control Tower**, the service AWS built
to automate standing up and operating exactly that kind of governed multi-account environment, so a platform
team doesn't hand-assemble every OU, SCP, audit trail, and log-archive account from scratch. Read part 1
first if you haven't: every term here (OU, SCP, delegated administration) is an Organizations concept Control
Tower is orchestrating, not a new one.

## Table of Contents

- [🎯 What You'll Learn](#-what-youll-learn)
- [Why This Matters](#why-this-matters)
- [What AWS Control Tower Actually Is](#what-aws-control-tower-actually-is)
- [The Landing Zone](#the-landing-zone)
- [Controls (Guardrails): Preventive, Detective, and Proactive](#controls-guardrails-preventive-detective-and-proactive)
- [Account Factory](#account-factory)
- [Account Factory for Terraform (AFT)](#account-factory-for-terraform-aft)
- [The Dashboard and Drift Detection](#the-dashboard-and-drift-detection)
- [Landing Zone Versions and Updates](#landing-zone-versions-and-updates)
- [Extending Control Tower: Customizations](#extending-control-tower-customizations)
- [IAM: What Control Tower Needs to Do Its Job](#iam-what-control-tower-needs-to-do-its-job)
- [AWS Control Tower vs. a Hand-Rolled Landing Zone vs. AWS Organizations Alone](#aws-control-tower-vs-a-hand-rolled-landing-zone-vs-aws-organizations-alone)
- [What It Costs](#what-it-costs)
- [Common Mistakes](#common-mistakes)
- [Where to Practice](#where-to-practice)
- [Further Reading](#further-reading)

## 🎯 What You'll Learn

- What a "landing zone" means in AWS's own vocabulary, and what AWS Control Tower actually automates versus
  what you'd otherwise hand-build with raw AWS Organizations, SCPs, and CloudTrail.
- The difference between a **control** (Control Tower's current term) and the older **guardrail** terminology,
  and the three control behaviors: preventive, detective, and proactive.
- How **Account Factory** turns "provision a new, compliant AWS account" from a multi-day manual checklist
  into a governed, repeatable, self-service workflow.
- **Account Factory for Terraform (AFT)**, the officially-supported way enterprises manage Control Tower
  account provisioning as code instead of through the console wizard.
- How Control Tower's dashboard surfaces **drift**, accounts or resources that no longer match what Control
  Tower expects, and why drift matters operationally.
- When to reach for Control Tower versus hand-assembling the same governance with raw Organizations
  primitives, and the real tradeoffs (setup time, flexibility, lock-in) either way.

## Why This Matters

Every enterprise AWS reference architecture published in the last several years, AWS's own Well-Architected
Framework, the multi-account strategy whitepaper, and virtually every large consultancy's cloud foundation
offering, converges on the same shape: a dedicated management account, a security/audit OU, a log-archive
account nobody but auditors can write to, and guardrails that are enforced *before* an engineer can misconfigure
something, not just detected after the fact. Building that by hand, correctly, the first time, across every OU,
every SCP, every CloudTrail organization trail, every centralized logging bucket, is a genuinely large amount
of undifferentiated, get-it-wrong-once-and-regret-it work.

AWS Control Tower exists because that setup is common enough, and risky enough to get subtly wrong, that AWS
productized it: describe the landing zone you want (or, more often, accept AWS's own well-tested defaults),
and Control Tower orchestrates every one of those Organizations primitives correctly, then keeps watching for
drift afterward. It doesn't replace anything from part 1 of this document; it automates assembling it.

> [!NOTE]
> This document continues using **northwind-analytics** as its running example. Imagine northwind-analytics
> has already built the OU structure and SCPs from `TUTORIAL.md` by hand, and is now evaluating whether Control
> Tower would have gotten them there faster, and would keep them honest about drift going forward, as the
> organization keeps growing past a handful of accounts.

## What AWS Control Tower Actually Is

**AWS Control Tower automates setting up and governing a secure, compliant, multi-account AWS environment,
based on AWS's own best-practice blueprints.** If AWS Organizations is the raw material (accounts, OUs,
policy types), Control Tower is the pre-fabricated, inspected assembly built from that material, plus an
ongoing inspector that keeps checking the assembly hasn't been quietly altered.

```mermaid
flowchart TD
    ct["AWS Control Tower"]
    org["AWS Organizations<br/>(account tree, SCPs)"]
    ct_trail["Org-wide CloudTrail trail"]
    ct_config["Org-wide AWS Config recording"]
    ct_sso["IAM Identity Center<br/>(enabled automatically)"]
    ct_log["Log Archive account"]
    ct_audit["Audit account"]
    ct_af["Account Factory"]
    ct_controls["Controls (guardrails)"]

    ct --> org
    ct --> ct_trail
    ct --> ct_config
    ct --> ct_sso
    ct --> ct_log
    ct --> ct_audit
    ct --> ct_af
    ct --> ct_controls

    class ct accent
    class org info
    class ct_trail,ct_config,ct_controls warn
    class ct_sso,ct_log,ct_audit ok
    class ct_af alt

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*Control Tower is an orchestrator sitting on top of AWS Organizations: everything it sets up is still an
Organizations primitive (an OU, an SCP, a trusted-access grant) underneath, provisioned and kept in sync
automatically instead of by hand.*

## The Landing Zone

**A landing zone is the well-architected, pre-configured multi-account environment Control Tower creates for
you the first time you enable it.** Setting one up (via the console wizard, or the `AWS::ControlTower::
LandingZone` CloudFormation resource, which takes a landing-zone manifest as its configuration) provisions,
in one guided operation:

- The organization root and a starting OU structure (a **Security OU** by default).
- A dedicated **Log Archive account**, which becomes the single, centrally-controlled destination for every
  account's CloudTrail logs and AWS Config history; ordinary account administrators don't get write access to
  it, so an attacker (or a panicking engineer) inside a compromised account can't tamper with or delete the
  evidence.
- A dedicated **Audit account**, which becomes the delegated administrator for security-relevant services and
  the account a security team actually works out of day to day.
- **Mandatory controls** applied automatically (see the next section) across every account the landing zone
  governs.
- **IAM Identity Center enabled automatically**, as the landing zone's default way to grant human access
  across every account it manages, rather than per-account IAM users; see
  [`../identity-center/TUTORIAL.md`](../identity-center/TUTORIAL.md) for what that service does on its own.

> [!WARNING]
> Setting up (or decommissioning) a landing zone is a genuinely heavyweight, largely one-time, organization-wide
> operation, not a quick lab you spin up and tear down repeatedly. It touches every account in your
> organization, takes real wall-clock time to complete (commonly 30-60+ minutes), and is not something to
> practice against a shared or production AWS Organizations root. This service group's built hands-on pattern
> (see [`README.md`](README.md)) deliberately practices the Organizations-level primitives (OUs, SCPs) a
> landing zone assembles, rather than standing up a full Control Tower landing zone in a disposable lab
> account, for exactly this reason.

## Controls (Guardrails): Preventive, Detective, and Proactive

**A control (Control Tower's current term; older documentation and many blog posts still say "guardrail")
is a high-level, ongoing governance rule enforced across the accounts it's applied to.** Controls come in
three behaviors:

| Behavior | How it works | Example |
|---|---|---|
| **Preventive** | Implemented as an SCP; stops the disallowed action from ever succeeding, the same way part 1's SCPs work | Deny disabling CloudTrail organization-wide |
| **Detective** | Implemented as an AWS Config rule; flags non-compliant resources after the fact rather than blocking the action | Alert when an S3 bucket becomes publicly readable |
| **Proactive** | Implemented as a CloudFormation hook; blocks a non-compliant resource from being *provisioned* in the first place, checked at deploy time rather than after | Block a CloudFormation stack from deploying an unencrypted RDS instance |

Controls also carry a **guidance category**: **mandatory** (applied automatically, can't be disabled, e.g. the
controls protecting the Log Archive and Audit accounts themselves), **strongly recommended** (AWS's best
practice, opt-in but heavily encouraged), and **elective** (available for specific compliance frameworks or
use cases, entirely opt-in).

```mermaid
flowchart LR
    control["A Control Tower control"]
    prevent["Preventive<br/>(SCP)"]
    detect["Detective<br/>(Config rule)"]
    proactive["Proactive<br/>(CFN hook)"]
    mandatory["Mandatory"]
    recommended["Strongly recommended"]
    elective["Elective"]

    control --> prevent
    control --> detect
    control --> proactive
    control --> mandatory
    control --> recommended
    control --> elective

    class prevent crit
    class detect warn
    class proactive info
    class mandatory accent
    class recommended alt
    class elective muted

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*Every control is one of three enforcement mechanisms (each reusing a service you already met: SCPs from part
1, Config rules from [`../config/TUTORIAL.md`](../config/TUTORIAL.md)) crossed with one of three guidance
categories.*

Controls are enabled at the OU level, and the CloudFormation resource that expresses this is
`AWS::ControlTower::EnabledControl`, taking a `ControlIdentifier` (which control) and a `TargetIdentifier`
(which OU). This is the practical, incremental operation a platform team performs regularly, adding a new
control to an already-existing landing zone, as distinct from the one-time, heavyweight landing-zone bootstrap
itself.

> [!TIP]
> **Best Practice**: enable strongly-recommended controls deliberately and incrementally, OU by OU, rather
> than all at once organization-wide. A control that's correct for your Production OU may be too strict for
> Sandbox; rolling out one OU at a time gives you a chance to catch that before it blocks legitimate work
> everywhere simultaneously.

## Account Factory

**Account Factory turns provisioning a new, compliant AWS account into a standardized, self-service workflow**
instead of a manual checklist someone has to remember and execute correctly every time. Through the Control
Tower console (or, more commonly at scale, through AWS Service Catalog's Account Factory product), a requester
picks an account name, email, and target OU, and Account Factory:

1. Creates the new AWS account through Organizations (the same `CreateAccount` primitive from part 1).
2. Applies the current mandatory and OU-assigned controls to it automatically, before anyone gets a chance to
   use it unguarded.
3. Provisions the baseline networking (a default VPC configuration, if your landing zone's blueprint
   specifies one) and IAM Identity Center access for the requester.

This is the mechanism that makes "every new account starts compliant, not eventually made compliant" actually
true at scale: without it, a growing organization either bottlenecks every new account on a manual platform-team
ticket, or accounts start out ungoverned and get guardrails retrofitted (or, in practice, never do).

## Account Factory for Terraform (AFT)

**Account Factory for Terraform (AFT) is AWS's officially supported module for managing Control Tower account
provisioning entirely as Terraform code**, for organizations that want account requests to go through the same
pull-request, code-review, CI/CD workflow as every other piece of infrastructure, rather than a console form.
An account request becomes a Terraform configuration (account name, email, OU, baseline customizations to
apply) committed to a repository; AFT's own pipeline picks it up, provisions the account through Account
Factory, and applies any account-specific customization (IAM roles, budgets, tagging defaults) automatically
afterward.

> [!NOTE]
> AFT is the pattern most platform-engineering-mature enterprises actually run in production once they're past
> a handful of accounts: account creation becomes indistinguishable, in review and audit terms, from any other
> infrastructure change. It's tracked as a planned hands-on pattern for this service group (see "Where to
> Practice" below) rather than built yet, since exercising it meaningfully needs an already-running Control
> Tower landing zone as a prerequisite.

## The Dashboard and Drift Detection

**The Control Tower dashboard gives central administrators one place to see the health of the entire landing
zone**: how many accounts exist, which controls are enabled where, and, critically, **drift**: any account or
resource that no longer matches what Control Tower expects it to be. Drift happens when someone modifies a
Control-Tower-managed resource directly (deleting the organization trail Control Tower created, detaching an
SCP Control Tower attached, modifying the Log Archive bucket's policy) instead of through Control Tower itself.

```mermaid
stateDiagram-v2
    [*] --> InSync
    InSync --> Drifted: A managed resource is<br/>modified outside Control Tower
    Drifted --> Remediating: Administrator runs<br/>Update Landing Zone / Reset
    Remediating --> InSync: Managed resources<br/>restored to expected state
    Drifted --> Drifted: Left unaddressed;<br/>compliance guarantee no longer holds

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    class InSync ok
    class Drifted crit
    class Remediating warn
```

*Drift is the state where Control Tower's own guarantees (every account has these controls, this account can't
touch that log bucket) stop being true, until it's explicitly detected and remediated.*

> [!CAUTION]
> Drift isn't just cosmetic. A drifted account may look governed on paper while a control that used to protect
> it (an SCP, a Config rule) has quietly stopped applying. Treat a drift notification on the Control Tower
> dashboard with the same urgency as a failed AWS Config compliance check; it means a guarantee you were
> relying on may no longer hold.

## Landing Zone Versions and Updates

Control Tower ships its landing zone blueprint as a versioned artifact (the `AWS::ControlTower::LandingZone`
resource's `Version` property, e.g. `3.3`); AWS periodically releases new versions adding controls, fixing
issues, or changing defaults. Updating an existing landing zone to a new version is itself a controlled,
reviewable operation (you see exactly what will change before applying it), rather than a silent background
upgrade, which matters because a landing zone update can change SCPs and controls applied across every account
in the organization simultaneously.

## Extending Control Tower: Customizations

Beyond Account Factory's own baseline, most enterprises apply **Customizations for AWS Control Tower (CfCT)**,
an AWS-provided solution that layers additional CloudFormation stacks, SCPs, and configuration onto every
account Control Tower provisions, automatically, driven by a manifest file in a source-controlled repository.
This is how a platform team adds organization-specific requirements (a mandatory VPC endpoint configuration, a
company-specific tagging SCP, a baseline monitoring stack) on top of what Control Tower's own defaults provide,
without hand-editing every new account after Account Factory creates it.

## Home Region and Multi-Region Governance

**Control Tower operates from a single "home Region," the Region where its landing zone resources (the
dashboard, the underlying state) live, but it governs controls across every Region you enable.** When you set
up a landing zone, you choose your home Region (commonly the Region closest to your primary operations or
your compliance jurisdiction) and a set of **governed Regions**: every Region where Control Tower's preventive
and detective controls actually apply. A control enabled for an OU applies in every governed Region
simultaneously, not per-Region individually, which is precisely what makes a region-restriction control (the
same idea as part 1's region-restriction SCP) effective: an account can't simply "do the disallowed thing in a
Region Control Tower forgot to watch."

> [!NOTE]
> Adding a new governed Region to an already-running landing zone is itself a landing-zone update (see
> "Landing Zone Versions and Updates" above), not an instant toggle; plan it the same way you'd plan any other
> organization-wide control change, with a rollout window and a rollback plan.

## The Shared Accounts in Depth: Log Archive and Audit

The two accounts every landing zone creates automatically deserve their own attention, since they carry more
of the actual security guarantee than any single control does:

- **Log Archive account**: the write-once destination for every governed account's CloudTrail trail and AWS
  Config history. Its own bucket policies are themselves protected by mandatory controls, specifically so that
  an administrator (or an attacker) in a compromised workload account has no path to reach in and delete the
  evidence of what happened, the exact failure mode that made the Code Spaces incident (see
  [`TUTORIAL.md`](TUTORIAL.md)'s "Why This Matters") unrecoverable.
- **Audit account**: the delegated-administrator home for security tooling (Security Hub, GuardDuty, and,
  once you wire it in, AWS Config's own delegated administration; see
  [`../config/TUTORIAL.md`](../config/TUTORIAL.md#aws-config-for-organizations)). A security team works out of
  this account day to day; the management account itself stays essentially untouched.

> [!TIP]
> **Best Practice**: nobody, not even senior platform engineers, should have standing interactive access to
> the Log Archive account. If a workflow genuinely needs to read archived logs (a security investigation, an
> audit request), grant time-boxed, logged access through IAM Identity Center rather than standing IAM users,
> and treat any unexpected sign-in to that account as an incident-worthy event on its own.

## Migrating Existing Accounts and OUs into Control Tower

A common real-world scenario: an organization already has AWS Organizations set up by hand, exactly like
`TUTORIAL.md`'s pattern-1 exercise, and later decides to adopt Control Tower rather than continuing to
hand-maintain every SCP. Control Tower supports **enrolling an existing OU** (bringing its accounts under
Control Tower's governance and applying its mandatory controls to them) rather than requiring you to start
over with a brand-new organization. This is a one-way, carefully-staged operation: Control Tower evaluates the
existing account's configuration for conflicts with its own mandatory controls before completing enrollment,
and any conflicting hand-written SCP or resource typically needs to be reconciled first.

```mermaid
flowchart LR
    manual["Hand-built Organizations<br/>(TUTORIAL.md pattern 1)"]
    eval["Control Tower evaluates<br/>the existing OU for conflicts"]
    enroll["OU enrolled;<br/>mandatory controls applied"]
    governed["Account now Control-Tower-governed"]

    manual --> eval --> enroll --> governed

    class manual info
    class eval warn
    class enroll accent
    class governed ok

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef alt fill:#e9eafb,stroke:#4550c4,color:#10161c
    classDef rose fill:#fbe7f0,stroke:#b8306f,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
```

*Adopting Control Tower later doesn't mean discarding an existing hand-built Organizations structure; it means
layering Control Tower's automation and drift detection on top of it, OU by OU.*

## Enterprise Adoption Signals

A few concrete signals from how enterprises actually adopt this service, worth carrying into how you evaluate
it for your own organization:

- **Regulated industries** (financial services, healthcare) lean heavily on Control Tower's mandatory controls
  and centralized Log Archive account specifically because auditors ask for exactly the guarantee it provides:
  a provably tamper-resistant audit trail, separated from the accounts being audited.
- **Fast-growing engineering organizations** adopt Account Factory (and eventually AFT) primarily to solve a
  different problem: the platform team becoming a bottleneck on "can we get a new AWS account" requests as
  headcount and team count grow.
- **Organizations with existing, heavily customized Organizations setups** (large enterprises that built their
  landing zone years before Control Tower existed) are the group most likely to stay on a hand-rolled
  Organizations-only model, or adopt Control Tower incrementally OU by OU rather than organization-wide, since
  their existing SCPs and account structure represent years of accumulated, hard-won institutional knowledge
  that a wholesale migration risks disturbing.

## IAM: What Control Tower Needs to Do Its Job

Control Tower's own service-linked roles handle most of its cross-account orchestration automatically once
enabled; the IAM surface a platform team actually manages day-to-day is narrower:
`controltower:CreateLandingZone`/`UpdateLandingZone` (landing zone lifecycle, tightly restricted to a very
small group), `controltower:EnableControl`/`DisableControl` (control management, appropriate for a broader
platform-team role), and `controltower:ListEnabledControls`/`GetLandingZone` for read-only audit/reporting
access. As with Organizations itself, keep landing-zone-lifecycle permissions separate from and more tightly
held than day-to-day control-management permissions.

## AWS Control Tower vs. a Hand-Rolled Landing Zone vs. AWS Organizations Alone

| | Setup effort | Ongoing drift detection | Flexibility | Best fit |
|---|---|---|---|---|
| **AWS Organizations alone** (part 1) | You design and build every OU/SCP/trail yourself | None built in; you'd build your own | Maximum; every primitive is yours to compose | Small estates, or teams that want full control over every guardrail's exact shape |
| **AWS Control Tower** | Minutes to hours, guided, AWS-tested defaults | Built in, dashboard-visible | High, via customizations (CfCT) and AFT, but within Control Tower's own model | Most growing enterprises; the default recommendation in nearly every current AWS reference architecture |
| **A fully hand-rolled landing zone (custom Terraform/CFN, no Control Tower)** | Significant upfront engineering investment | None built in; you'd build your own, again | Maximum | Organizations with requirements Control Tower's model genuinely can't express, or regulatory reasons to avoid an AWS-managed control plane |

## A Representative Set of Enabled Controls

To make "controls" concrete, here's a representative slice of what a landing zone actually enables, spanning
all three behaviors from the earlier table:

| Control | Behavior | Guidance | What it stops or flags |
|---|---|---|---|
| Disallow changes to the Log Archive account's CloudTrail configuration | Preventive | Mandatory | Nobody, including account admins, can quietly stop logging to the central archive |
| Disallow public read access to the Log Archive S3 bucket | Preventive | Mandatory | The archived evidence itself can never become publicly reachable |
| Detect whether MFA is enabled for the root user | Detective | Strongly recommended | Flags accounts where the single highest-privilege credential has no second factor |
| Detect S3 buckets with public read or write access | Detective | Strongly recommended | The same class of misconfiguration behind the Deep Root Analytics breach (see [`../config/TUTORIAL.md`](../config/TUTORIAL.md)) |
| Disallow launching EC2 instances with a public IP in specific subnets | Preventive | Elective | Enforces a network segmentation requirement specific to an organization's own architecture |
| Block non-compliant RDS storage encryption at deploy time | Proactive | Elective | Stops an unencrypted database from ever being created, rather than flagging it afterward |

```mermaid
quadrantChart
    title Setup effort vs. flexibility, by governance approach
    x-axis Low setup effort --> High setup effort
    y-axis Low flexibility --> High flexibility
    quadrant-1 High effort, high flexibility
    quadrant-2 Low effort, high flexibility
    quadrant-3 Low effort, low flexibility
    quadrant-4 High effort, low flexibility
    "AWS Control Tower":::ok: [0.3, 0.55]
    "Organizations alone (hand-rolled)":::warn: [0.75, 0.85]
    "Fully custom landing zone (no Control Tower)":::crit: [0.9, 0.9]

    classDef ok color: #1f8a4c
    classDef warn color: #b8650f
    classDef crit color: #b3261e
```

*Control Tower deliberately trades some flexibility for a large drop in setup effort; a fully hand-rolled
landing zone maximizes flexibility at the cost of building and maintaining every guardrail yourself.*

## What It Costs

**AWS Control Tower itself has no additional service charge.** You pay only for what it provisions on your
behalf: the AWS Config recording and rule evaluations across every governed account (see
[`../config/TUTORIAL.md`](../config/TUTORIAL.md)'s "What It Costs" section for those figures), the S3 storage
for the centralized CloudTrail/Config logs in the Log Archive account, and, if you choose to deploy Security
Hub or GuardDuty alongside it, whatever those services separately charge. For a landing zone governing a
handful of accounts, the dominant cost is almost always AWS Config's per-configuration-item and
per-rule-evaluation pricing, multiplied across every account.

## Common Mistakes

| Mistake | Why it hurts | Fix |
|---|---|---|
| Standing up a landing zone against a production AWS Organizations root as a first experiment | Landing zone setup touches every existing account; an unexpected result isn't easily undone | Practice against a fresh, disposable AWS Organizations root in a personal/sandbox payer account first |
| Modifying a Control-Tower-managed resource directly (the org trail, the Log Archive bucket policy, an attached SCP) | Creates drift; Control Tower's dashboard will flag it, but the guarantee it was providing is broken until remediated | Make the change through Control Tower (an updated control, a landing zone update) instead of editing the underlying resource directly |
| Treating Account Factory's console wizard as the only way to provision accounts at scale | Doesn't scale past a handful of requests; no code review trail for who requested what | Adopt Account Factory for Terraform (AFT) once account requests become routine |
| Enabling every strongly-recommended control organization-wide on day one | Can break legitimate workflows across every account simultaneously with no gradual rollout | Enable controls OU by OU, starting with the lowest-stakes OU |
| Assuming Control Tower replaces the need to understand Organizations | Every control is still an SCP, Config rule, or CFN hook underneath; troubleshooting a blocked action still means reading the underlying SCP | Keep [`TUTORIAL.md`](TUTORIAL.md)'s Organizations concepts fresh; Control Tower automates them, it doesn't hide them from you when something needs debugging |
| Skipping a rollback plan before a landing zone version update | An update can change controls across every governed account at once; discovering a problem after the fact means every account felt it | Review the update's change summary, test against a low-stakes OU's expected behavior conceptually first, and know how to revert before applying org-wide |

## Control Tower and Cost Governance

Control Tower doesn't replace AWS Budgets or Cost Explorer, but it's frequently the trigger that gets an
organization to adopt them consistently: Account Factory's account-creation workflow is a natural place to
attach a default budget and billing alert to every new account automatically (via a CfCT customization or an
AFT post-provisioning step), so cost visibility is baked in from an account's very first day instead of
something a team remembers to configure eventually, the same "compliant from birth, not eventually" principle
Account Factory applies to security controls.

## What It Costs

## Where to Practice

Control Tower's own hands-on patterns are tracked as planned rather than built yet, for the reasons the
"Why This Matters" and landing-zone warning above explain: a landing zone is a heavyweight, org-wide,
largely one-time operation, not a natural fit for a repeatable spin-up/tear-down lab. The practical hands-on
pattern this service group ships today exercises the Organizations-level primitives (OUs, SCPs) a landing zone
assembles under the hood; see [`TUTORIAL.md`](TUTORIAL.md)'s own "Where to Practice" section.

| # | Pattern | Status |
|---|---|---|
| 1 | Landing zone setup in a disposable sandbox Organizations root | ⏳ planned |
| 2 | Enabling a specific control (preventive/detective/proactive) on an existing OU | ⏳ planned |
| 3 | Account Factory for Terraform (AFT) account-request workflow | ⏳ planned |
| 4 | Customizations for AWS Control Tower (CfCT) manifest-driven stack rollout | ⏳ planned |

## Summary

Control Tower's whole value proposition compresses to one sentence: it takes the multi-account governance
pattern part 1 of this document teaches you to build by hand, OU by OU and SCP by SCP, and turns it into a
guided, versioned, drift-monitored product, at the cost of operating within Control Tower's own opinions about
how that governance should be structured. For most growing organizations that tradeoff is a clear win; for
organizations with either very simple needs (Organizations alone is plenty) or very specific, unusual
governance requirements Control Tower's model can't express, hand-rolling remains the right call. Either way,
understanding the Organizations primitives from part 1 is what lets you actually reason about what Control
Tower did on your behalf, and debug it when a control blocks something you didn't expect.

## Further Reading

- [AWS Control Tower User Guide: What Is AWS Control Tower?](https://docs.aws.amazon.com/controltower/latest/userguide/what-is-control-tower.html)
- [AWS Control Tower User Guide: Plan Your Landing Zone](https://docs.aws.amazon.com/controltower/latest/userguide/planning-your-deployment.html)
- [AWS::ControlTower::LandingZone CloudFormation Resource](https://docs.aws.amazon.com/AWSCloudFormation/latest/TemplateReference/aws-resource-controltower-landingzone.html)
- [AWS Control Tower Controls Reference](https://docs.aws.amazon.com/controltower/latest/controlreference/all-global-identifiers.html)
- [AWS Prescriptive Guidance: Account Factory for Terraform](https://docs.aws.amazon.com/prescriptive-guidance/latest/terraform-aws-provider-best-practices/aft.html)
- [AWS Samples: Customizations for AWS Control Tower](https://docs.aws.amazon.com/controltower/latest/userguide/cfct-overview.html)
