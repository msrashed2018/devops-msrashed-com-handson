# GitHub Actions Pipeline Hardening

**What you'll learn:** finding four real, distinct GitHub Actions security anti-patterns in one workflow
file — the "pwn request" pattern, a mutable third-party action reference, an unpinned `curl | bash`
install, and missing least-privilege `GITHUB_TOKEN` permissions — each matching a genuine documented
incident, plus branch protection as code.

**Prerequisites:** the [`gh` CLI](https://cli.github.com/), a text editor. No cluster or cloud account needed.

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no workflow yet
start/        — the naive "before" state: one workflow file with four real, distinct vulnerabilities
QUESTION.md   — the exercise: find and explain all four, then fix them and add branch protection
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. This exercise is workflow-file analysis and editing — there's no local
service to run; the acceptance criteria are about what you find and how you fix the file.

## Clean up

Nothing to clean up — no local services or infrastructure were created.
