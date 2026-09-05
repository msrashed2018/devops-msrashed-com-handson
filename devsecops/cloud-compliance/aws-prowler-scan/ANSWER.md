# Answer / Walkthrough — Cloud Compliance Scanning with Prowler

Reference solution for `QUESTION.md`. Read this after attempting each task yourself — this one's real
findings are genuinely yours, so this document is more about methodology than a fill-in-the-blanks answer.

## Task 1-2 — least privilege, and real framework coverage

The `SecurityAudit` and `ViewOnlyAccess` managed policies exist precisely because "give the scanning tool
admin so it definitely has enough access" is a real, common, and unnecessary mistake — Prowler's actual
checks never need write access to anything; they only ever call read-only APIs to inspect configuration.
Scoping the identity that runs it to exactly that is the same least-privilege discipline this course has
applied to CI/CD deploy credentials and Kubernetes ServiceAccounts, applied here to a security tool
itself — the tool doing the auditing shouldn't itself become the highest-value target in the account.

`prowler aws --list-compliance` typically surfaces 70+ supported frameworks (CIS at multiple version
levels, SOC 2, PCI-DSS, HIPAA, ISO 27001, NIST, and more) — a single scan's underlying checks are mapped
to many frameworks simultaneously, so running against `cis_4.0_aws` and `soc2_aws` separately in Task 2
isn't two separate scanning passes conceptually, just two different **framework lenses** applied to
largely the same underlying check results.

## Task 3 — triage methodology (a template, since your actual findings are your own)

A representative worked example, in the same shape you should be producing for your own three:

> **Finding:** "S3 Bucket does not have server-side encryption enabled" (a real, commonly-flagged check).
> **Severity:** Medium (as Prowler classifies it, though see below).
> **Compliance mapping:** CIS AWS Foundations Benchmark (a specific control number your own report will
> show), and SOC 2's "Confidentiality" trust service criterion.
> **Reachability reasoning:** if this bucket holds only public, non-sensitive static assets (e.g. a
> website's public image files), the *actual* real-world risk of missing encryption-at-rest is low
> despite the check firing — encryption at rest protects against a specific threat model (someone gaining
> unauthorized access to the underlying storage medium itself), which matters far more for a bucket
> holding customer PII or credentials than one holding public marketing images. If the bucket instead
> holds any customer data, backups, or logs with sensitive content, this becomes a genuinely high
> real-world priority regardless of Prowler's default severity label.
> **Remediation:** enable default bucket encryption (`aws s3api put-bucket-encryption`) with SSE-S3 or
> SSE-KMS depending on whether a customer-managed key is already a requirement elsewhere in the
> organization's key-management strategy — and if IaC (Terraform) manages this bucket, fix it there
> specifically so it doesn't silently drift back on the next `apply` (tying to this course's IaC scanning
> material — the config-as-code fix, not just a one-time console click).

**The pattern to repeat for your own three findings:** name the finding and its raw severity, map it to
the specific control (not just "SOC 2" broadly — the specific criterion), reason about whether your
account's *actual* usage of that resource makes it more or less urgent than the raw label suggests, and
give a remediation step specific enough that someone else could execute it without asking you a follow-up
question.

## Task 4 — continuous compliance scanning

```yaml
# complete/.github/workflows/compliance-scan.yml
name: Weekly Compliance Scan

on:
  schedule:
    - cron: "0 6 * * 1"   # every Monday, 06:00 UTC
  workflow_dispatch:

permissions:
  contents: read
  id-token: write   # OIDC — no static AWS access keys stored anywhere

jobs:
  prowler:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7

      - name: Assume least-privilege scan role via OIDC
        uses: aws-actions/configure-aws-credentials@e3dd6a429d7300a6a4c196c26e071d42e0343502 # v4.0.2
        with:
          role-to-assume: arn:aws:iam::123456789012:role/prowler-scan-role
          aws-region: us-east-1

      - name: Run Prowler
        run: |
          pip install prowler
          prowler aws --compliance cis_4.0_aws,soc2_aws \
            --output-formats html,json-ocsf \
            --output-directory prowler-output/

      - name: Upload report as build artifact
        uses: actions/upload-artifact@834a144ee995460fba8ed112a2fc961b36a5ec5 # v4.3.6
        with:
          name: prowler-compliance-report
          path: prowler-output/
```

**Why this specifically requires `role-to-assume` via OIDC, not a stored `AWS_ACCESS_KEY_ID`/
`AWS_SECRET_ACCESS_KEY` secret:** a static AWS key sitting in GitHub repo secrets is exactly another
long-lived credential that can leak — the same workload-identity principle from the Secrets Management
& IAM material, here applied to the scanning pipeline itself rather than an application. The GitHub
Actions OIDC token proves this specific workflow's identity to AWS directly; nothing static is ever
stored, and the role's own trust policy (matching Task 1's `init/prowler-scan-role-trust-policy.json`
shape, extended with a `sub` claim condition scoping it to this exact repository/workflow) is what
controls who can assume it — the exact same `bound_claims`-style scoping already covered for Vault's
JWT/OIDC auth method elsewhere in this course, applied here to an AWS IAM role trust policy instead.

**Why a real report is uploaded as a build artifact rather than printed/committed anywhere:** this keeps
the actual findings (which do contain real account details) inside GitHub's own access-controlled
artifact storage — reviewable by anyone with repo access, without ever writing sensitive account
configuration details into this public repository's git history.

## See also

The tutorial's own [Compliance Frameworks & Master Cheat Sheet](https://craftops.msrashed.com/tutorials/devsecops/06-compliance-and-cheatsheet)
chapter covers SOC 2, ISO 27001, PCI-DSS, and GDPR/HIPAA in full depth, and its "Audit Evidence" section
covers exactly why *proof* a control was followed matters as much as the control itself.
