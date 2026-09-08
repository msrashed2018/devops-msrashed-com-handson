# AWS

Hands-on labs for individual AWS services, one folder per service. Each service directory carries its
own `TUTORIAL.md` (a comprehensive, standalone concept walkthrough for that one service, covering its
full feature breadth, with diagrams) and a `README.md` indexing the practice-mode examples beneath it.
See [`.claude/rules/example-structure.md`](../../.claude/rules/example-structure.md)'s "Service groups"
section for why AWS gets this extra grouping level instead of a flat example list.

Where it makes sense for the service, examples come in up to four parallel **practice modes** teaching
the exact same real-world scenario through a different tool (AWS Console, AWS CLI, Terraform, and AWS
CloudFormation), so you can build the same muscle memory however you learn best, or work through all
four. See [`.claude/rules/aws-handson.md`](../../.claude/rules/aws-handson.md) for the full contract
these demos follow (not published to the public repo, but every AWS example here follows it
consistently), including the expectation that a service's examples grow over time to cover its full
feature surface, not just one narrow scenario.

## Services

| Service | What it covers | Status |
|---|---|---|
| [`config/`](config/) | Continuous configuration compliance monitoring and auto-remediation | ✅ (1 of 6 planned patterns built) |
| [`organizations/`](organizations/) | Multi-account governance: AWS Organizations (OUs, SCPs) and AWS Control Tower (landing zones, guardrails) | ✅ (1 of 7 planned patterns built) |
| [`identity-center/`](identity-center/) | Centralized workforce access: permission sets and account assignments, replacing per-account IAM users | ✅ (1 of 5 planned patterns built) |

More services (S3, EC2, VPC, ...) are added as their matching hands-on demos are built. See the
[AWS Cloud Architecture tutorial series](https://craftops.msrashed.com/tutorials/aws-cloud-architecture)
on craftops.msrashed.com for the full source content this catalog tracks against.
