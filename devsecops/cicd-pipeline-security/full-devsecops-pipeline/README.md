# The Capstone: A Full Secure Pipeline Blueprint

**What you'll learn:** orchestrating every tool from this entire series — secret scanning, SAST, SCA,
IaC scanning, container image scanning, SBOM generation, keyless signing, DAST, and a final policy gate
— into one correctly-ordered, correctly-gated GitHub Actions pipeline. This is the tutorial's own
"Secure Pipeline Blueprint" diagram, built as real, runnable YAML.

**Prerequisites:** none new — every command reused here was already installed for an earlier demo in
this series. This exercise is about the workflow file's structure, not new tooling.

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
— specifically its "Putting It All Together: A Secure Pipeline Blueprint" section.

This is the **capstone guided-practice example** for the whole `devsecops/` series — do it after
completing (or at least skimming) every earlier demo, since it reuses commands from all of them. See
`QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough. Do the exercise yourself
before reading the answer.

## Repository structure

```
init/         — bootstrap only: a clean, already-secure checkout-api app (no new vulnerability here —
                this exercise is about pipeline orchestration, not application code)
start/        — the naive "before" state: a single-job pipeline that builds and deploys with ZERO
                automated security checks — "bolt-on security" from the very start of this course
QUESTION.md   — the exercise: design the full job graph on paper, then implement all 11 stages
ANSWER.md     — full reference walkthrough — read after attempting your own design, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. Task 1 explicitly asks you to sketch the job graph on paper **before** writing
any YAML — don't skip straight to Task 2.

## Clean up

Nothing to clean up locally — this exercise is workflow-file design and doesn't require standing up
local infrastructure (each individual tool it references has its own clean-up in its own demo).
