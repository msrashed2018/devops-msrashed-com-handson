# Pre-Commit & CI Secret Scanning

**What you'll learn:** how gitleaks and trufflehog catch a hardcoded credential before it ever leaves a
developer's machine (a pre-commit hook), and again in CI as a backstop — plus the hands-on proof that
"removing" a secret from a git file's latest commit does **not** remove it from history.

**Prerequisites:** [gitleaks](https://github.com/gitleaks/gitleaks#installing) CLI,
[trufflehog](https://github.com/trufflesecurity/trufflehog#install) CLI, Python 3.11+, `pip`, `git`.

**Related tutorial:** [DevSecOps Part 4 — Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam) (also ties to [Part 1 — Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)'s pipeline diagram, step 1)

**Related cheat sheets:** [gitleaks](https://craftops.msrashed.com/cheatsheets/gitleaks), [trufflehog](https://craftops.msrashed.com/cheatsheets/trufflehog)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: the checkout-notifier app skeleton, no credentials anywhere yet
start/        — the naive "before" state: config.py hardcodes a real-shaped AWS key + Stripe secret
                directly in source, about to be committed — the exact "sin" this exercise fixes
QUESTION.md   — the exercise: install the scanners, reproduce the "still in git history" problem,
                then build complete/ yourself
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through installing the tools, reproducing the problem, and
building `complete/` step by step — there's no separate "run it" sequence beyond what's in there.

## Clean up

```bash
rm -rf /tmp/checkout-notifier-practice /tmp/checkout-notifier-complete
```
