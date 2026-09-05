# Exercise — IaC Scanning with tfsec and Checkov

**Covers:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
— catching misconfigured infrastructure before it's ever provisioned.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Why this matters

Misconfigured cloud infrastructure — a publicly exposed database, an IAM policy granting far more than
it should — is consistently one of the most common real-world causes of actual cloud breaches, and
unlike an application-code bug, it can expose an entire dataset the moment `terraform apply` runs, with
no attacker skill required beyond knowing where to look. `start/main.tf` has two real, common mistakes:
an unencrypted, publicly-accessible RDS database, and an IAM policy with wildcard `Action`/`Resource`.
Neither has been applied to real AWS — this exercise is entirely static analysis.

## Task 1 — run both scanners and compare what each reports

```bash
pip install checkov
brew install tfsec   # or see https://aquasecurity.github.io/tfsec/latest/guides/installation/

tfsec start/
checkov -d start/
```

Read the actual output of both. Confirm each flags the unencrypted RDS instance, the publicly-accessible
RDS instance, and the wildcard IAM policy — note the exact check IDs each tool reports (they use
different naming schemes from each other).

## Task 2 — understand Checkov's graph-based advantage

Checkov builds a resource-relationship graph, not just per-resource pattern matching — it can catch
issues that only exist because of how two resources interact (e.g., a bucket that's private on its own
`aws_s3_bucket_acl` but has no account-level `aws_s3_account_public_access_block`, so it's still
effectively exposed at the account level). Add a resource to `start/main.tf` for `aws_db_instance` that
demonstrates you understand this distinction: research and add one aspect of RDS configuration (hint:
deletion protection, or automated backups) that a purely single-resource scanner might miss context for,
and confirm which of the two tools (if either) catches it.

## Task 3 — build `complete/`: fix both resources

1. `storage_encrypted = true` on the RDS instance.
2. `publicly_accessible = false`.
3. Remove the hardcoded `password` — add a comment explaining it should come from a secrets manager at
   apply time (`aws_db_instance` supports `manage_master_user_password = true` as of recent provider
   versions — research whether that's a better fix than a Vault-sourced value here, and justify your
   choice).
4. Scope the IAM policy down to exactly what a checkout service plausibly needs (e.g., specific SQS/S3
   actions on specific resource ARNs, not `*`/`*`).
5. Confirm both scanners report **zero** findings against `complete/` for these two resources.

## Task 4 — a justified suppression, and CI wiring

Pick one finding (from either tool) against your *fixed* `complete/` resources that you judge to be a
false positive or genuinely not applicable for this exercise's scope (e.g., a check expecting a
production-grade backup retention window that doesn't matter for a throwaway practice resource). Add a
suppression comment inline (`#checkov:skip=CKV_AWS_XXX:<your justification>` for Checkov, or the
equivalent tfsec `#tfsec:ignore:<rule-id>` annotation) — never a blanket ignore-everything config.

Write `complete/.github/workflows/iac-scan.yml` running both `tfsec` and `checkov` on every push/PR
against `*.tf` files, failing the job on any unsuppressed finding.

## Acceptance criteria — you're done when:

- [ ] Both `tfsec` and `checkov` report findings against `start/main.tf`, and you've noted their
  different check-ID naming.
- [ ] You've researched and added one RDS configuration aspect relevant to Checkov's graph-based
  detection, and noted whether either tool actually caught it.
- [ ] `complete/main.tf` has zero unsuppressed findings from both tools.
- [ ] You have one inline suppression with a real, specific justification comment — not a blanket
  ignore-everything config.
- [ ] `complete/.github/workflows/iac-scan.yml` runs both tools and gates the pipeline.
