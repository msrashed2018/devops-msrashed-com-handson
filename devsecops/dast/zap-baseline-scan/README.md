# DAST with OWASP ZAP

**What you'll learn:** running a passive baseline scan and an active full scan with OWASP ZAP against a
real, deliberately vulnerable app (OWASP Juice Shop), why active scans must never target production, and
how to structure a CI pipeline that keeps that line enforced automatically.

**Prerequisites:** Docker, `curl`.

**Related tutorial:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)

**Related cheat sheet:** [owasp-zap](https://craftops.msrashed.com/cheatsheets/owasp-zap)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — docker-compose.yml standing up OWASP Juice Shop, the deliberately vulnerable DAST target
start/        — a real, dangerous CI mistake: a workflow running ZAP's ACTIVE scan directly against a
                "production" URL on every push — find and fix it
QUESTION.md   — the exercise: baseline scan, active scan, fix the CI mistake, tune false positives
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through standing up the target, running both scan types, and
building `complete/` step by step.

## Clean up

```bash
docker compose -f init/docker-compose.yml down
```
