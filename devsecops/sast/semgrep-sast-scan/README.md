# SAST with Semgrep

**What you'll learn:** how Semgrep's data-flow (taint) analysis catches SQL injection and OS command
injection before they ship, how to write a custom rule for a house-specific anti-pattern, and how to
wire diff-aware scanning into GitHub Actions with SARIF upload to GitHub Code Scanning.

**Prerequisites:** Python 3.11+, `pip`, `git`.

**Related tutorial:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)

**Related cheat sheet:** [semgrep](https://craftops.msrashed.com/cheatsheets/semgrep)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: the checkout-api app skeleton, no endpoints wired up yet
start/        — the naive "before" state: a working order-search + host-diagnostics API containing a
                real SQL injection and a real OS command injection (OWASP A03:2021 Injection)
QUESTION.md   — the exercise: find both vulnerabilities, write a custom rule, fix them, wire up CI
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through installing Semgrep, confirming both vulnerabilities,
writing a custom rule, and building `complete/` step by step.

## Clean up

```bash
rm -f /tmp/checkout-api.db
```
