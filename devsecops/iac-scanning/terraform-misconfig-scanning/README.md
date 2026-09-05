# IaC Scanning with tfsec and Checkov

**What you'll learn:** catching misconfigured infrastructure (an unencrypted, publicly-accessible
database; a wildcard IAM policy) with tfsec and Checkov before it's ever provisioned, understanding
Checkov's graph-based cross-resource detection, and gating a pipeline on both tools.

**Prerequisites:** Terraform CLI, [tfsec](https://aquasecurity.github.io/tfsec/latest/guides/installation/), `pip` (for Checkov).

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)

**Related cheat sheets:** [tfsec](https://craftops.msrashed.com/cheatsheets/tfsec), [checkov](https://craftops.msrashed.com/cheatsheets/checkov)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: an empty Terraform provider config, no resources yet
start/        — the naive "before" state: an unencrypted, publicly-accessible RDS instance and a
                wildcard IAM policy — real, common misconfigurations, never applied to real AWS
QUESTION.md   — the exercise: run both scanners, understand Checkov's graph advantage, fix and gate
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through running both scanners and building `complete/` step by
step. No real AWS account or credentials are needed — everything here is static analysis.

## Clean up

No persistent state — nothing was ever applied to real infrastructure.
