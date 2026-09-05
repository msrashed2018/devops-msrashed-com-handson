# SonarQube Quality Gates

**What you'll learn:** running a self-hosted SonarQube Community Edition server, defining a real
enterprise Quality Gate policy via the Web API ("Quality Gate as code," not click-ops), and enforcing it
as a real CI merge gate.

**Prerequisites:** Docker + Docker Compose, the [`sonar-scanner` CLI](https://docs.sonarsource.com/sonarqube-server/analyzing-source-code/scanners/sonarscanner/), Python 3.11+, `pip`, `curl`.

**Related tutorial:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)

**Related cheat sheet:** [sonar-scanner](https://craftops.msrashed.com/cheatsheets/sonar-scanner)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — docker-compose.yml (SonarQube CE) + sonar-project.properties skeleton
start/        — the naive "before" state: pricing_engine.py with an eval() security hotspot, a
                high-complexity function, duplicated logic, and zero test coverage
QUESTION.md   — the exercise: stand up SonarQube, define a Quality Gate via the API, fix the code
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through `docker compose up`, the baseline scan, defining the
Quality Gate via `curl` against the SonarQube Web API, and building `complete/` step by step.

## Clean up

```bash
docker compose -f init/docker-compose.yml down -v
```
