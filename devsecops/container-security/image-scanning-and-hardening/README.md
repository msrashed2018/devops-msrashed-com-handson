# Container Image Scanning & Dockerfile Hardening

**What you'll learn:** scanning a container image for OS/runtime CVEs with Trivy, proving that a baked-in
Dockerfile secret survives in layer history regardless of later instructions, and hardening a Dockerfile
with a pinned minimal base image, a multi-stage build, and a non-root user.

**Prerequisites:** Docker, the [Trivy CLI](https://trivy.dev/latest/getting-started/installation/).

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)

**Related cheat sheet:** [trivy](https://craftops.msrashed.com/cheatsheets/trivy)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: the order-worker app skeleton, not containerized yet
start/        — the naive "before" state: a Dockerfile using ubuntu:latest, running as root, with a
                baked-in credential and a single-stage build
QUESTION.md   — the exercise: scan it, prove the root/secret problems, harden it, wire up CI
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through building and scanning the insecure image, then building
`complete/` step by step.

## Clean up

```bash
docker rmi order-worker:insecure order-worker:hardened 2>/dev/null || true
```
