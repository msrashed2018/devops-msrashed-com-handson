# Cloud Compliance Scanning with Prowler

**What you'll learn:** auditing a real AWS account against real compliance frameworks (CIS, SOC 2) with
Prowler, using a dedicated least-privilege scanning identity, triaging real findings with severity +
compliance mapping + reachability reasoning, and wiring continuous compliance scanning into a scheduled
GitHub Actions workflow using OIDC.

**Prerequisites:** the AWS CLI, `pip`, and access to a real AWS account (even a personal/free-tier one —
every Prowler check used here is read-only).

**Related tutorial:** [Compliance Frameworks & Master Cheat Sheet](https://craftops.msrashed.com/tutorials/devsecops/06-compliance-and-cheatsheet)

This is a **guided-practice example** — and the most "real" one in this series: it audits your own
actual AWS account rather than a synthetic vulnerable app. See `QUESTION.md` for the exercise and
`ANSWER.md` for the reference walkthrough/methodology.

> [!WARNING]
> Never commit Prowler's raw output, your real AWS account ID, or real resource ARNs anywhere in this
> public repo — see the top-level `no-secrets-public-repo.md` rule and `QUESTION.md`'s warning.

## Repository structure

```
init/         — a least-privilege IAM role trust policy skeleton for a dedicated scanning identity
start/        — deliberately has no synthetic app — this demo audits your REAL existing AWS account
QUESTION.md   — the exercise: set up least-privilege scanning access, run real compliance scans, triage
                real findings, wire up scheduled scanning
ANSWER.md     — full reference walkthrough/methodology — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. Read its warning about never committing scan output before running anything.

## Clean up

```bash
aws iam detach-role-policy --role-name prowler-scan-role --policy-arn arn:aws:iam::aws:policy/SecurityAudit
aws iam detach-role-policy --role-name prowler-scan-role --policy-arn arn:aws:iam::aws:policy/job-function/ViewOnlyAccess
aws iam delete-role --role-name prowler-scan-role
rm -rf prowler-output/
```
