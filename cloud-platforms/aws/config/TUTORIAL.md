# AWS Config: Continuous Configuration Compliance

**What this document is:** a standalone, comprehensive walkthrough of AWS Config: what it is, why it
exists, how it actually works under the hood, and the vocabulary you need before touching the hands-on
exercises in this directory. Researched against AWS's own current documentation (linked throughout and
in Further Reading), not written from memory. If you already know the basics and just want to start
building, skip to [Where to Practice](#where-to-practice).

## Table of Contents

- [🎯 What You'll Learn](#-what-youll-learn)
- [Why This Matters](#why-this-matters)
- [What AWS Config Actually Is](#what-aws-config-actually-is)
- [The Core Recording Pipeline](#the-core-recording-pipeline)
- [Configuration Items, the Unit of Record](#configuration-items--the-unit-of-record)
- [Data Retention](#data-retention)
- [Advanced Queries](#advanced-queries)
- [Config Rules, Evaluating Compliance](#config-rules--evaluating-compliance)
- [Remediation, Closing the Loop Automatically](#remediation--closing-the-loop-automatically)
- [Conformance Packs, Rules as a Deployable Bundle](#conformance-packs--rules-as-a-deployable-bundle)
- [Multi-Account, Multi-Region Aggregation](#multi-account-multi-region-aggregation)
- [AWS Config for Organizations](#aws-config-for-organizations)
- [IAM, What Config Needs to Do Its Job](#iam--what-config-needs-to-do-its-job)
- [AWS Config vs. CloudTrail vs. Trusted Advisor vs. Security Hub](#aws-config-vs-cloudtrail-vs-trusted-advisor-vs-security-hub)
- [What It Costs](#what-it-costs)
- [Common Mistakes](#common-mistakes)
- [Where to Practice](#where-to-practice)
- [Further Reading](#further-reading)

## 🎯 What You'll Learn

- What a **Configuration Item** is, and why Config's real value is the *history* of them, not just the
  latest snapshot.
- How **Config Rules** turn a configuration item into a compliance verdict, and the difference between
  an AWS managed rule and a custom one.
- How **automatic remediation** closes the loop, so a misconfiguration doesn't just get flagged, it
  gets fixed, in minutes, with nobody paged.
- How to query account-wide compliance data with **advanced queries** (a real SQL subset), and how long
  Config actually keeps that history around by default.
- How **conformance packs** and **organization config rules** turn a single account's compliance setup
  into something deployed once and enforced everywhere, including accounts that don't exist yet.
- Where Config fits next to CloudTrail, Trusted Advisor, and Security Hub, four services that sound
  similar and get confused constantly, each answering a genuinely different question.

## Why This Matters

> [!IMPORTANT]
> On June 12, 2017, security researcher Chris Vickery discovered an Amazon S3 bucket belonging to
> Deep Root Analytics, a data firm working for the Republican National Committee, configured for public
> access. It held roughly 1.1 terabytes of data on an estimated 198 million American voters, names,
> dates of birth, home addresses, phone numbers, and modeled political and religious affiliations. The
> exposure wasn't reported publicly until UpGuard disclosed it on June 19, a week later. Nobody at Deep
> Root Analytics knew the bucket was public until an outside researcher found it by chance.

That is precisely the failure mode AWS Config exists to close. A public S3 bucket is not a subtle bug: it's a boolean, checkable in milliseconds. The problem was never *detectability*; it was that nothing
was continuously *checking*. If Deep Root Analytics had AWS Config running with the
`s3-bucket-level-public-access-prohibited` managed rule and automatic remediation attached to it, the
bucket would have been evaluated as non-compliant and had its public access blocked within minutes of
becoming public, before a researcher one Google dork away from the S3 endpoint ever needed to look at
all. The gap between "an incident a security company discovers a week later" and "a compliance rule
that self-heals before anyone notices" is exactly the gap AWS Config is built to close.

The tutorial series this document is based on puts it directly: AWS Config is "the direct, concrete
implementation of the 'continuous compliance' idea" (see
[AWS Config: Continuous Configuration Compliance](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance)
in the AWS Cloud Architecture series).

## What AWS Config Actually Is

**AWS Config is a service that continuously records the configuration state of the resources in your
account, and evaluates that state against rules you define.** Every time a tracked resource changes (a
security group rule is edited, an S3 bucket policy is replaced, an EC2 instance is launched or
terminated), Config captures a timestamped, versioned snapshot of what that resource looked like at that
exact moment. It then hands that snapshot to any rule that cares about that resource type, and each rule
answers one yes/no question: is this resource compliant?

That's the whole idea in one sentence. Everything else in this document is detail on how that loop
actually runs, and how to make it *act* on what it finds instead of just recording it.

## The Core Recording Pipeline

Before Config can evaluate anything, it needs to actually be recording. Three pieces work together, and
they must be created in this order: get the order wrong, and the later steps fail with confusing
permission or "resource not found" errors.

```mermaid
sequenceDiagram
    participant Admin as Platform engineer
    participant Recorder as Configuration Recorder
    participant Bucket as S3 bucket (delivery target)
    participant Channel as Delivery Channel
    participant Config as AWS Config service

    Admin->>Recorder: 1. Create recorder (IAM role, which resource types to track)
    Admin->>Bucket: 2. Create/designate an S3 bucket
    Admin->>Channel: 3. Create delivery channel (points recorder output at the bucket)
    Admin->>Config: 4. start-configuration-recorder
    Config-->>Recorder: Recording begins
    Note over Config,Bucket: From here on, every tracked resource change<br/>produces a Configuration Item, delivered to the bucket
```

*The recorder must exist before the delivery channel references it, and the delivery channel must exist
before you start the recorder. Config enforces this dependency order; it isn't just a style
convention.*

- **Configuration Recorder**: the component that actually watches for changes. You give it an IAM role
  (so it can call `Describe*`/`List*`/`Get*` across the services it tracks) and a **recording group**:
  either `allSupported=true` (track every resource type Config knows how to track) or an explicit list of
  resource types. You also decide whether to `includeGlobalResourceTypes` (IAM users, groups, roles, and
  policies aren't scoped to one region, so this flag controls whether they get tracked at all), and if you
  run Config in more than one region, you almost always want this `true` in exactly one region, not
  every region, to avoid duplicate global-resource tracking.
- **Delivery Channel**: where the recorder's output actually lands. This needs an S3 bucket (required, for
  the full configuration history), and optionally an SNS topic (for near-real-time change notifications)
  and a delivery frequency for periodic configuration snapshots.
- **Starting the recorder**: creating a recorder does not start it. `start-configuration-recorder` (CLI)
  or the equivalent console toggle is what actually flips recording on; skipping this is the single most
  common reason a freshly-set-up Config "isn't recording anything."

> [!NOTE]
> As of the current API, a **recording strategy** and **exclusion list** let you record *all supported
> types except* an explicit exclusion list, instead of only an explicit inclusion list. This is useful
> once an account has enough resource types that maintaining an inclusion list by hand becomes its own
> chore. Start with `allSupported=true` for a first account; reach for exclusions once you understand
> which resource types you genuinely don't need tracked.

## Configuration Items: the Unit of Record

Every time a tracked resource changes state, Config writes one **Configuration Item (CI)**: a structured
JSON snapshot of that resource's attributes, its relationships to other resources (an EC2 instance's CI
references its security groups, its subnet, its attached EBS volumes), and metadata about when and how
the change happened. CIs are immutable and timestamped, Config never edits a CI, it only ever appends a
new one.

```mermaid
flowchart TD
    Change["Resource change happens<br/>(SG rule edited, bucket policy replaced,<br/>instance launched)"] --> CI["Config writes a new<br/>Configuration Item"]
    CI --> History[("Full CI history,<br/>per resource,<br/>stored durably")]
    CI --> Rules["Every applicable Config Rule<br/>evaluates this CI"]
    Rules -->|"passes"| Compliant["COMPLIANT"]
    Rules -->|"fails"| NonCompliant["NON_COMPLIANT"]
    NonCompliant --> Remediation["Remediation action,<br/>if one is configured"]

    classDef info fill:#e5f0fa,stroke:#1d6fb8,color:#10161c
    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
    class Change,CI info
    class History muted
    class Compliant ok
    class NonCompliant,Remediation crit
```

*A single resource change fans out to two independent outcomes: it gets durably recorded (left branch)
and it gets evaluated by every rule that applies to it (right branch), these are not sequential steps a
learner needs to wait on, Config does both continuously.*

**Why the history matters more than the snapshot.** A dashboard that only shows current state answers
"is this compliant right now", useful, but limited. The CI history answers a much more valuable
question during an incident: *"what did this security group actually look like three hours ago, before
the outage started?"* Reconstructing that from memory or scattered change-request tickets during a live
incident is slow and error-prone; querying it from Config's own timeline is one API call
(`get-resource-config-history`). This is a genuinely underrated feature, most engineers reach for Config
only for compliance scanning and don't realize the same data answers "what changed, and exactly when"
during root-cause analysis.

> [!TIP]
> **Best practice:** treat Config's CI history as a first output to check during any incident with a
> "something got misconfigured" shape, before manually reconstructing a timeline from Slack messages and
> change tickets. It is almost always faster, and it is authoritative: it reflects what AWS's own APIs
> actually reported, not what someone remembers changing.

## Data Retention

**Config doesn't keep configuration history forever by default: it keeps it for 7 years (2557 days)
unless you set a shorter period.** A `RetentionConfiguration` controls how long CIs stay queryable via
`get-resource-config-history` before Config deletes them; the current-state CI for a still-existing
resource is never deleted regardless of age, only the historical trail behind it ages out.

```bash
# Keep 1 year of configuration history instead of the 7-year default
aws configservice put-retention-configuration --retention-period-in-days 365
```

There is only one retention configuration per account per region: you can't set a longer retention
window for one resource type and a shorter one for another. Pick the shortest window that still covers
your organization's actual investigation and audit-evidence needs (a compliance framework like PCI-DSS
or SOC 2 may set the effective floor here), not the maximum by default; longer retention has a real,
if modest, storage cost in the delivery S3 bucket.

## Advanced Queries

Beyond per-resource history lookups, Config supports a genuinely underused feature: a **SQL-like query
language** (via the `SelectResourceConfig` API, or the Query Editor in the console) that lets you ask
account-wide questions across every recorded resource in one call, instead of checking resources one at
a time.

```sql
-- Every S3 bucket in the account, by resource ID
SELECT resourceId WHERE resourceType = 'AWS::S3::Bucket'

-- Compliance counts by status, across every evaluated resource
SELECT configuration.complianceType, COUNT(*)
WHERE resourceType = 'AWS::Config::ResourceCompliance'
GROUP BY configuration.complianceType
```

```bash
aws configservice select-resource-config \
  --expression "SELECT resourceId, resourceType WHERE resourceType = 'AWS::S3::Bucket'"
```

This supports `WHERE`, `GROUP BY`, `ORDER BY`, and aggregate functions (`AVG`, `COUNT`, `MAX`, `MIN`,
`SUM`) over a real subset of SQL `SELECT` syntax. Wildcards work only on property *values*, only as a
suffix (`bucket-name*`, not `*bucket-name`), never on property keys.

> [!TIP]
> **Best practice:** reach for an advanced query instead of scripting a loop over
> `describe-compliance-by-config-rule` results when the real question is account-wide ("how many S3
> buckets exist right now, and how many of them are non-compliant with encryption?") rather than about
> one specific resource. It's one API call against data Config already has, instead of N calls plus your
> own aggregation logic.

## Config Rules: Evaluating Compliance

A **Config Rule** is the unit that actually answers "is this resource compliant?" Every rule has a
**source**, where its evaluation logic comes from, and most rules also have a **scope**, restricting
which resources it evaluates (by resource type, tag, or a specific resource ID).

```mermaid
flowchart LR
    subgraph Sources["Rule sources"]
        Managed["AWS managed rule<br/>(~200+ pre-built,<br/>owner: AWS)"]
        Lambda["Custom Lambda rule<br/>(owner: CUSTOM_LAMBDA,<br/>your own logic)"]
        Guard["Custom Policy rule<br/>(owner: CUSTOM_POLICY,<br/>Guard DSL, no Lambda to run)"]
    end
    Sources --> Eval{"Evaluate against<br/>a Configuration Item"}
    Eval -->|"true"| Compliant["COMPLIANT"]
    Eval -->|"false"| NonCompliant["NON_COMPLIANT"]
    Eval -->|"can't evaluate"| NA["NOT_APPLICABLE /<br/>INSUFFICIENT_DATA"]

    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef muted fill:#eaeef1,stroke:#c3ccd4,color:#10161c
    class Managed,Lambda,Guard accent
    class Compliant ok
    class NonCompliant crit
    class NA muted
```

*Three different places rule logic can come from, but all three feed the exact same COMPLIANT /
NON_COMPLIANT verdict downstream, the rest of the pipeline (dashboards, aggregation, remediation)
doesn't care which source produced the evaluation.*

- **AWS managed rules** are the fastest path to real coverage, AWS maintains over 200 of them, covering
  the checks almost every account needs: `s3-bucket-level-public-access-prohibited`,
  `restricted-ssh` (flags a security group allowing unrestricted inbound SSH),
  `iam-root-mfa` / `ROOT_ACCOUNT_MFA_ENABLED`, `encrypted-volumes`, and many more. You reference one by
  its `SourceIdentifier` and Config runs the check, no code to write or maintain.
- **Custom Lambda rules** let you write arbitrary evaluation logic in a Lambda function when no managed
  rule covers your specific requirement (an internal naming convention, a company-specific tagging
  policy, a check against an internal system Config has no native awareness of).
- **Custom Policy rules** use AWS's **Guard** policy-as-code DSL instead of a Lambda function, you write
  a declarative policy document, and Config evaluates it directly with no function to deploy, cold-start,
  or pay for separately.

Each rule also has a **trigger type**: **configuration changes** (evaluate the instant a relevant CI is
recorded, the low-latency default for most security-shaped rules) or **periodic** (evaluate on a fixed
schedule regardless of whether anything changed, useful for checks that depend on external state Config
itself doesn't track, like "has this credential been rotated in the last 90 days").

> [!WARNING]
> A rule with **no scope restriction** evaluates every matching resource type across the *entire*
> account. That's usually what you want for an account-wide security baseline, but it also means a
> single sloppy custom Lambda rule with an expensive `Describe*` call inside it runs once per matching
> resource, every time any of them change. A naming-convention rule scoped by tag to one team's resources
> is far cheaper, and far less likely to page the wrong team, than the same rule left unscoped.

## Remediation: Closing the Loop Automatically

Detecting non-compliance is only half the value; **remediation** is what actually closes the Deep Root
Analytics-shaped gap from the top of this document. A remediation configuration attaches an action to a
specific rule, so that every time that rule evaluates a resource as `NON_COMPLIANT`, the action can run
against it, either automatically, or held for a human to trigger with one click.

```mermaid
stateDiagram-v2
    [*] --> COMPLIANT
    COMPLIANT --> NON_COMPLIANT: Resource drifts<br/>(e.g. bucket made public)
    NON_COMPLIANT --> Remediating: Remediation configured<br/>and triggered
    Remediating --> COMPLIANT: SSM Automation succeeds,<br/>re-evaluation confirms fix
    Remediating --> NON_COMPLIANT: Remediation fails<br/>(retried up to MaximumAutomaticAttempts)
    NON_COMPLIANT --> [*]: No remediation configured, <br/>stays flagged until someone acts

    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    classDef crit fill:#fbe8e6,stroke:#b3261e,color:#10161c
    classDef warn fill:#fbeee0,stroke:#b8650f,color:#10161c
    class COMPLIANT ok
    class NON_COMPLIANT crit
    class Remediating warn
```

*Without a remediation configuration attached, `NON_COMPLIANT` is a dead end that just sits on a
dashboard, the state machine only self-heals when a remediation action is wired up.*

A remediation configuration's action is always an **SSM Automation document** (also called a runbook), either one of AWS's own pre-built `AWSConfigRemediation-*` documents, or a custom one you author. Key
fields:

| Field | What it controls |
|---|---|
| `TargetId` | The SSM Automation document to run, e.g. `AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock` |
| `Automatic` | `true` runs the remediation the instant the rule flags a resource, with no human in the loop; `false` requires someone to trigger it manually from the Config console per finding |
| `Parameters` | Either a `StaticValue` (a fixed value, like the IAM role ARN the automation assumes) or a `ResourceValue` of `RESOURCE_ID` (dynamically filled in with the specific non-compliant resource's ID, this is what lets one remediation configuration fix *any* bucket the rule flags, not just one hardcoded bucket) |
| `MaximumAutomaticAttempts` / `RetryAttemptSeconds` | How many times, and how far apart, Config retries a failed automatic remediation before giving up and leaving the resource flagged |
| `ExecutionControls.SsmControls` | `ConcurrentExecutionRatePercentage` (how many non-compliant resources get remediated in parallel) and `ErrorPercentage` (Config stops issuing new remediations for this rule if failures exceed this threshold, a circuit breaker so one bad automation document doesn't fire destructively across an entire account) |

> [!CAUTION]
> **Automatic remediation is real infrastructure automation, not a passive alert.** A remediation
> document that changes IAM policies or deletes resources, misconfigured with `Automatic: true` and a
> scope that's broader than intended, can cause a genuine outage at machine speed across every matching
> resource in the account. Start every new remediation as `Automatic: false` (manual trigger), confirm it
> does exactly what you expect against one deliberately non-compliant test resource, and only then flip
> it to automatic, the same "verify on one instance before you automate the fleet" discipline that
> applies to any auto-remediation system, not just this one.

## Conformance Packs: Rules as a Deployable Bundle

Hand-wiring a dozen individual rules and remediation configurations in every account doesn't scale past a
handful of accounts. A **conformance pack** is a YAML template bundling a set of Config rules (and
optionally their remediation actions) into one deployable unit, AWS ships pre-built packs for common
frameworks (CIS AWS Foundations Benchmark, PCI-DSS, operational best practices), and you can author your
own. Deploy one pack, get every rule and remediation inside it, in one operation, and when deployed
through an AWS Organizations conformance pack, the same bundle rolls out to every member account
automatically, including ones added to the org later.

## Multi-Account, Multi-Region Aggregation

A single Config recorder only sees its own account and region. Real organizations run dozens of accounts
across multiple regions, and a security team needs one place to see compliance across all of them, that
role is filled by a **Configuration Aggregator**: a resource, created once in a designated
security/audit account, that pulls compliance and configuration data from every source account and
region you authorize into one queryable view.

```bash
# In the aggregator (security-audit) account: aggregate every account in
# the AWS Organization, across every enabled region
aws configservice put-configuration-aggregator \
  --configuration-aggregator-name org-wide-aggregator \
  --organization-aggregation-source '{
    "RoleArn": "arn:aws:iam::123456789012:role/ConfigAggregatorRole",
    "AllAwsRegions": true
  }'
```

> [!IMPORTANT]
> **Enable Config as part of the initial landing zone, before workload accounts are populated, not
> after.** Every resource created before Config starts recording has zero configuration history from day
> one; if something misconfigured happens in that early window, there's no historical record to
> investigate it against later, and no automated rule ever evaluated it in the first place. Retrofitting
> compliance tooling onto hundreds of already-existing, already-untracked resources is far more expensive
> than starting with it enabled from the account's first minute.

## AWS Config for Organizations

The aggregator above is **read-only**: it gives one account visibility into every other account's
compliance data, but it doesn't deploy anything. **Organization config rules** and **organization
conformance packs** are the deployment side: called once, from the AWS Organizations management account
(or a registered delegated administrator account), they roll a rule or a whole conformance pack out to
every member account in the organization automatically, including accounts added later.

```bash
# Deploy one managed rule across every account in the organization
aws configservice put-organization-config-rule \
  --organization-config-rule-name org-s3-public-access-prohibited \
  --organization-managed-rule-metadata '{
    "RuleIdentifier": "S3_BUCKET_LEVEL_PUBLIC_ACCESS_PROHIBITED"
  }'

# Deploy a whole conformance pack (rules + remediation) org-wide
aws configservice put-organization-conformance-pack \
  --organization-conformance-pack-name org-baseline-security \
  --template-s3-uri s3://my-conformance-pack-templates/baseline-security.yaml
```

> [!NOTE]
> Both calls require organization-level permissions: only the management account, or a delegated
> administrator explicitly registered for `config-multiaccountsetup.amazonaws.com` (an organization can
> register up to 3 delegated administrators), can create or update an organization config rule or
> organization conformance pack. This is deliberately separate from the per-account recorder/rule
> permissions covered earlier: org-wide deployment is a materially higher-privilege operation.

This is the mechanism that actually closes the loop this document opened with: a rule like
`s3-bucket-level-public-access-prohibited`, deployed as an **organization** config rule from day one of
an AWS Organization's landing zone, means no member account, including ones that don't exist yet, can
ever accumulate an unmonitored public bucket in the first place.

```mermaid
flowchart TD
    Mgmt["Organizations management account<br/>(or a delegated administrator)"] -->|"put-organization-config-rule /<br/>put-organization-conformance-pack"| Org["AWS Organization"]
    Org --> A1["Member account A<br/>rule deployed automatically"]
    Org --> A2["Member account B<br/>rule deployed automatically"]
    Org --> A3["New member account,<br/>added next month<br/>rule deployed automatically too"]

    classDef accent fill:#f0e9fb,stroke:#6d43c0,color:#10161c
    classDef ok fill:#e5f5ea,stroke:#1f8a4c,color:#10161c
    class Mgmt,Org accent
    class A1,A2,A3 ok
```

*One call from the management account reaches every current member account, and every future one too:
the difference between "we remembered to configure this account" and "this account structurally cannot
skip it."*

## IAM: What Config Needs to Do Its Job

The Configuration Recorder assumes an IAM role (commonly named `ConfigRole` or similar) trusted by
`config.amazonaws.com`, carrying (at minimum) the AWS-managed `AWS_ConfigRole` policy, read-only
`Describe*`/`List*`/`Get*` permissions across every service Config records, plus `s3:PutObject` on the
delivery bucket. Automatic remediation adds a **separate** role, the `AutomationAssumeRole`, that the
SSM Automation document assumes to actually make changes (e.g. `s3:PutBucketPublicAccessBlock`). Keep
these two roles distinct: the recorder's role should stay read-only, and the remediation role should
carry only the specific write permissions its automation documents actually need, not a broad
administrator policy. Least-privilege here directly limits the blast radius if either role is ever
misused.

## AWS Config vs. CloudTrail vs. Trusted Advisor vs. Security Hub

Four AWS services get confused constantly because they all sound like "the compliance/security one."
Each answers a genuinely different question, reach for the one that actually answers what you're asking.

| Service | Question it answers | Reach for it when |
|---|---|---|
| **AWS Config** | "What does this resource's configuration look like *right now*, and has it ever looked like something non-compliant?" | You need to detect, track history of, or auto-remediate a *state*, a bucket's public-access setting, a security group's rules |
| **CloudTrail** | "*Who* called *which API*, *when*, and from *where*?" | You need the audit log of the actual API calls/actions, who deleted this resource, who assumed this role |
| **Trusted Advisor** | "What does AWS's own best-practice checklist say about this account, right now?" | A fast first-pass health check across cost, performance, security, and fault tolerance, not continuous, and the full check catalog needs a Business/Enterprise support plan |
| **Security Hub** | "Give me one aggregated view of findings from all my other security tools" | You're running multiple detection tools (GuardDuty, Inspector, Config rules, third-party) and need one prioritized findings dashboard instead of five separate consoles |

Config and CloudTrail are the pairing worth internalizing first: **CloudTrail tells you the security
group was changed by `arn:aws:iam::123456789012:user/j.smith` at `14:32:07 UTC`; Config tells you exactly
what the security group's rules looked like before and after that change.** An incident investigation
usually needs both, CloudTrail for *who* and *when*, Config for *what, precisely*.

## What It Costs

AWS Config bills on usage, not a flat fee: per **configuration item recorded** (continuous recording
runs roughly $0.003 per CI; a periodic-only recording mode runs higher per item since it batches less
efficiently) and per **rule evaluation** (roughly $0.001 per evaluation for the first 100,000 in a
region per month, dropping at higher tiers), plus conformance pack evaluations if you use them. In
practice this stays cheap for a single account with a reasonable rule set, the real cost driver at scale
is a very large, very volatile resource fleet (thousands of resources with frequent state changes)
generating a high CI volume. Check the
[official AWS Config pricing page](https://aws.amazon.com/config/pricing/) for current rates before
estimating a real bill, pricing pages change more often than this document will.

## Common Mistakes

| Mistake | What actually happens | Fix |
|---|---|---|
| Creating a recorder but never calling `start-configuration-recorder` | Nothing gets recorded; the recorder exists but is idle | Explicitly start it, creation and starting are two separate API calls |
| Enabling Config only *after* the first workload account is already built out | Every resource created before Config existed has zero history and was never evaluated | Enable Config (recorder + baseline rules) as part of initial account/landing-zone bootstrap |
| Setting `Automatic: true` on a remediation without testing it manually first | A misconfigured or overly broad automation document can change or break every matching resource in the account at once | Start every new remediation as manual, verify against one test resource, then flip to automatic |
| Confusing Config with CloudTrail | Looking in Config for "who made this change" (Config doesn't record identity/actor), or in CloudTrail for "what did this look like before" (CloudTrail doesn't store full resource state) | Use CloudTrail for the actor/action, Config for the state/history, see the comparison table above |
| Leaving a custom Lambda rule unscoped when it only needs to apply to one team's resources | The rule evaluates every matching resource account-wide, driving up evaluation cost and potentially paging the wrong team | Scope the rule by tag or resource type wherever the check genuinely doesn't need to be account-wide |

## Where to Practice

This document is the concept layer, covering AWS Config's full feature surface. The hands-on examples in
this directory grow over time to exercise that same surface, one real-world **pattern** at a time (see
`.claude/rules/aws-handson.md`'s "Full feature-breadth coverage" section): each pattern gets up to four
sibling examples teaching it through a different tool.

**Pattern 1: Continuous compliance + auto-remediation** (✅ built). Detect a public S3 bucket with AWS
Config and auto-remediate it, the exact pattern that would have closed the Deep Root Analytics gap.
Exercises: the core recording pipeline, an AWS managed rule, and both remediation modes.

| Practice mode | Example |
|---|---|
| AWS Console | [`console-driven-compliance-setup/`](console-driven-compliance-setup/) |
| AWS CLI | [`cli-driven-compliance-automation/`](cli-driven-compliance-automation/) |
| Terraform | [`terraform-compliance-as-code/`](terraform-compliance-as-code/) |
| AWS CloudFormation | [`cloudformation-compliance-as-code/`](cloudformation-compliance-as-code/) |

**Planned patterns** (⏳ not yet scaffolded, tracked here so the gap in feature-hands-on coverage stays
visible rather than silently forgotten):

| # | Pattern | Would exercise |
|---|---|---|
| 2 | Custom Lambda / Guard rule authoring | The "Config Rules" section's custom rule sources: writing your own compliance logic, not just referencing an AWS managed rule |
| 3 | Conformance pack deployment | Bundling rules + remediation into one deployable unit, including an AWS-provided CIS/PCI-DSS pack |
| 4 | Multi-account aggregation | A `Configuration Aggregator` in a dedicated security-audit account, pulling from multiple source accounts |
| 5 | Organization-wide rollout | `put-organization-config-rule` / `put-organization-conformance-pack` from an Organizations management account |
| 6 | Advanced queries for incident response | `SelectResourceConfig` account-wide queries as part of a real incident-investigation workflow |

Each built pattern is an independent guided-practice exercise (`QUESTION.md` sets the task and acceptance
criteria, `ANSWER.md` holds the full walkthrough). Pick one, or work through all four practice modes of
a pattern to see how the same concept looks from each angle.

## Further Reading

- [AWS Config Developer Guide](https://docs.aws.amazon.com/config/latest/developerguide/WhatIsConfig.html), the official concept and API reference
- [`put-configuration-recorder`, AWS CLI reference](https://docs.aws.amazon.com/cli/latest/reference/configservice/put-configuration-recorder.html)
- [`put-remediation-configurations`, AWS CLI reference](https://docs.aws.amazon.com/cli/latest/reference/configservice/put-remediation-configurations.html)
- [`s3-bucket-level-public-access-prohibited` managed rule](https://docs.aws.amazon.com/config/latest/developerguide/s3-bucket-level-public-access-prohibited.html)
- [`AWSConfigRemediation-ConfigureS3BucketPublicAccessBlock` SSM automation runbook](https://docs.aws.amazon.com/systems-manager-automation-runbooks/latest/userguide/automation-aws-block-public-s3-bucket.html)
- [Terraform AWS Provider, `aws_config_config_rule`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_config_rule)
- [Terraform AWS Provider, `aws_config_remediation_configuration`](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/config_remediation_configuration)
- [`SelectResourceConfig` API reference (advanced queries)](https://docs.aws.amazon.com/config/latest/APIReference/API_SelectResourceConfig.html)
- [Query Components for AWS Config](https://docs.aws.amazon.com/config/latest/developerguide/query-components.html)
- [`put-retention-configuration`, AWS CLI reference](https://docs.aws.amazon.com/cli/latest/reference/configservice/put-retention-configuration.html)
- [`put-organization-config-rule`, AWS CLI reference](https://docs.aws.amazon.com/cli/latest/reference/configservice/put-organization-config-rule.html)
- [`put-organization-conformance-pack`, AWS CLI reference](https://docs.aws.amazon.com/cli/latest/reference/configservice/put-organization-conformance-pack.html)
- [AWS Config pricing](https://aws.amazon.com/config/pricing/)
- [UpGuard, The RNC Files: Inside the Largest US Voter Data Leak](https://www.upguard.com/breaches/the-rnc-files), the incident this document opens with
- [AWS Config, Continuous Configuration Compliance (craftops.msrashed.com)](https://craftops.msrashed.com/tutorials/aws-cloud-architecture/01-fundamentals-and-account-structure#aws-config--continuous-configuration-compliance), the companion tutorial chapter
