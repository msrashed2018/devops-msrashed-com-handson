# CIS Docker Benchmark with Docker Bench for Security

**What you'll learn:** auditing the Docker daemon and running containers' actual runtime configuration
(not image content — see `image-scanning-and-hardening` for that) with Docker Bench for Security, and
the exact mechanism by which a mounted Docker socket equals host root.

**Prerequisites:** Docker, `git`.

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no containers running yet
start/        — the naive "before" state: a container run with three real, dangerous runtime flags
                (privileged, host PID namespace, Docker socket mount)
QUESTION.md   — the exercise: baseline scan, find the three problems, fix them, wire up CI
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through cloning Docker Bench, the baseline scan, and building
`complete/` step by step.

## Clean up

```bash
docker compose -f start/docker-compose.yml down 2>/dev/null || true
docker compose -f complete/docker-compose.yml down 2>/dev/null || true
rm -rf /tmp/docker-bench-security
```
