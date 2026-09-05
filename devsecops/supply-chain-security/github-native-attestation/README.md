# GitHub Native Artifact Attestations

**What you'll learn:** attesting build provenance with GitHub's own first-party `actions/attest-build-provenance` action — for both a plain release file and a container image — and an honest, specific comparison against cosign/Sigstore's portable, cross-platform approach.

**Prerequisites:** the [`gh` CLI](https://cli.github.com/), Docker (for the container-image task), and a real GitHub repository to push a workflow to for full verification.

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) — see also [`supply-chain-security/sbom-and-artifact-signing`](../sbom-and-artifact-signing/) for the cosign/Sigstore equivalent this demo's Task 4 asks you to compare against.

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no build/attestation yet
start/        — the naive "before" state: a real release artifact with no way to verify where it
                actually came from
QUESTION.md   — the exercise: attest a plain file, attest a container image, compare against cosign
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. Full verification requires pushing a real workflow to a GitHub repository — read the note at the top of the exercise before starting.

## Clean up

```bash
rm -f start/release-cli.tar.gz
```
