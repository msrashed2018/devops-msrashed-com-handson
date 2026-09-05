# Exercise — Cloud Compliance Scanning with Prowler

**Covers:** [Compliance Frameworks & Master Cheat Sheet](https://craftops.msrashed.com/tutorials/devsecops/06-compliance-and-cheatsheet)
— how DevSecOps tooling maps to real compliance controls, and audit evidence specifically.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

> [!WARNING]
> This exercise scans a **real AWS account** (Prowler's checks are all read-only — `Describe*`/`List*`/
> `Get*` API calls, nothing that modifies anything). **Never commit Prowler's raw output anywhere in this
> public repo** — it contains your real AWS account ID, real resource ARNs, and real configuration
> details. Add `prowler-output/` to your local `.gitignore` before running anything, and only ever write
> a manually **redacted** summary if you want to keep notes in this repo.

## The scenario

Unlike every other demo in this series, there's no synthetic vulnerable app here — you're auditing
**your own real AWS account's actual current configuration** against real compliance frameworks. This is
also the most realistic exercise in the series for exactly that reason.

## Task 1 — set up a dedicated, least-privilege scanning identity

Never run a security scanning tool using your personal admin credentials — this is the exact "principle
of least privilege" material from earlier in this course, applied to the tool doing the auditing itself.

```bash
aws iam create-role \
  --role-name prowler-scan-role \
  --assume-role-policy-document file://init/prowler-scan-role-trust-policy.json

aws iam attach-role-policy --role-name prowler-scan-role \
  --policy-arn arn:aws:iam::aws:policy/SecurityAudit
aws iam attach-role-policy --role-name prowler-scan-role \
  --policy-arn arn:aws:iam::aws:policy/job-function/ViewOnlyAccess
```

`SecurityAudit` and `ViewOnlyAccess` are AWS's own managed policies specifically designed for exactly
this — broad **read-only** visibility, zero ability to modify or delete anything. Assume this role
locally (`aws sts assume-role` or an AWS CLI profile configured to use it) before continuing — don't scan
using your everyday credentials.

## Task 2 — run Prowler against real compliance frameworks

```bash
pip install prowler
prowler aws --list-compliance   # see everything available for your provider

prowler aws --compliance cis_4.0_aws --output-formats html,json-ocsf --output-directory prowler-output/
prowler aws --compliance soc2_aws --output-formats html --output-directory prowler-output/
```

Open the generated HTML report. Read the actual findings against your real account — don't skip this,
the exercise's value depends on it being real.

## Task 3 — triage three real findings

For **three** findings from your actual scan (pick genuinely different severities if your account has
them), write down for each:

1. The finding itself, and its severity.
2. Which specific compliance control(s) it maps to (CIS, SOC 2, or another framework Prowler tagged it
   with).
3. Whether it's a genuine risk in **your specific account's actual usage**, or a lower real-world
   priority — apply the same reachability-style reasoning from the SCA demo, not just the raw severity.
4. A concrete remediation step — not "review and fix," an actual specific action.

## Task 4 — continuous compliance, not a one-time scan

A single Prowler run answers "are we compliant right now." A real organization needs the ongoing
version. Write `complete/.github/workflows/compliance-scan.yml` running Prowler on a **schedule**
(weekly), authenticating via **OIDC** (no static AWS access keys stored as a GitHub secret — the exact
workload-identity principle from the Secrets Management & IAM material, applied to a scanning pipeline
instead of an application), and uploading the report as a build artifact for review.

## Acceptance criteria — you're done when:

- [ ] You have a dedicated, least-privilege IAM role used only for scanning — not your personal/admin
  credentials.
- [ ] You've run a real Prowler scan against a real compliance framework and have real findings.
- [ ] You've triaged three real findings with severity, compliance mapping, reachability reasoning, and
  a concrete remediation step for each.
- [ ] `complete/.github/workflows/compliance-scan.yml` exists, runs on a schedule, and uses OIDC (no
  static AWS keys).
- [ ] You have NOT committed any raw Prowler output, real account ID, or real ARNs anywhere in this repo.
