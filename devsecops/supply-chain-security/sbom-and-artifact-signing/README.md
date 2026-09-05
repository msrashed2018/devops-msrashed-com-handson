# SBOM Generation & Artifact Signing

**What you'll learn:** generating a Software Bill of Materials with Syft, signing and verifying a
container image with cosign, proving exactly what a signature does and doesn't certify, and moving from
manual key-based signing to keyless signing via GitHub Actions OIDC — the exact trust gap SolarWinds
exploited.

**Prerequisites:** Docker, [Syft](https://github.com/anchore/syft#installation), [cosign](https://docs.sigstore.dev/cosign/system_config/installation/).

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)

**Related cheat sheets:** [syft](https://craftops.msrashed.com/cheatsheets/syft), [cosign](https://craftops.msrashed.com/cheatsheets/cosign)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: the invoice-generator app skeleton, not containerized yet
start/        — the naive "before" state: a reasonably hardened image, but with no SBOM, no signature,
                and no CI pipeline generating either
QUESTION.md   — the exercise: generate an SBOM, sign with a local key, prove what signing certifies,
                then move to real keyless signing via GitHub Actions
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through SBOM generation, key-based signing, and building
`complete/`'s keyless CI workflow step by step.

## Clean up

```bash
docker rmi invoice-generator:1.0.0 alpine:3.20 2>/dev/null || true
rm -f cosign.key cosign.pub invoice-generator-sbom.json
```
