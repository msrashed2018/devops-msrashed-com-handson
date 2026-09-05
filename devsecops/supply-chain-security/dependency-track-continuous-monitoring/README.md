# Continuous SBOM Monitoring with Dependency-Track

**What you'll learn:** the difference between generating an SBOM per build and continuously monitoring every SBOM you've ever generated against vulnerability data still being published today, using two independently-owned services that happen to share the same vulnerable transitive dependency.

**Prerequisites:** Docker, Docker Compose, `pip`, `curl`.

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) — see also [`supply-chain-security/sbom-and-artifact-signing`](../sbom-and-artifact-signing/) for point-in-time SBOM generation and signing.

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — docker-compose.yml standing up Dependency-Track (API server + frontend)
start/        — two unrelated services, shipping-rates and invoice-generator, sharing the same
                vulnerable transitive dependency neither team knows about
QUESTION.md   — the exercise: ingest both as SBOMs, prove the cross-project lookup, define a policy,
                then wire continuous upload into CI
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through `docker compose up`, generating and ingesting both SBOMs, and building `complete/` step by step.

## Clean up

```bash
docker compose -f init/docker-compose.yml down -v
rm -f start/shipping-rates/sbom.json start/invoice-generator/sbom.json
```
