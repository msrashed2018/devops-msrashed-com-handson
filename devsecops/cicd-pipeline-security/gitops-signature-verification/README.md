# Capstone: Enforcing Signature Verification at GitOps Deploy Time

**What you'll learn:** why ArgoCD itself never verifies an image's provenance, enforcing cosign signature verification at the cluster's own admission boundary with Kyverno (audit mode first, then enforce), and where "defense in depth" actually lives architecturally — the second, independent checkpoint alongside the `full-devsecops-pipeline` capstone's CI-time policy gate.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`, [cosign](https://docs.sigstore.dev/cosign/system_config/installation/), Docker, access to a container registry you can push to.

**Related tutorial:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) — see also [`supply-chain-security/sbom-and-artifact-signing`](../../supply-chain-security/sbom-and-artifact-signing/), [`kubernetes-security/kyverno-policies`](../../kubernetes-security/kyverno-policies/), [`cicd-pipeline-security/full-devsecops-pipeline`](../full-devsecops-pipeline/), and the real [`cicd-delivery/gitops-argocd`](../../../cicd-delivery/gitops-argocd/) examples elsewhere in this repo, which this demo directly builds on.

This is the **second capstone** in this series, tying together signing, Kyverno, and real GitOps deployment — do the demos it links above first. See `QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough.

## Repository structure

```
init/         — bootstrap instructions: kind + ArgoCD + Kyverno, nothing enforced yet
start/        — the naive "before" state: an ArgoCD Application deploying a real, unsigned public
                image with zero verification
QUESTION.md   — the exercise: prove the gap, sign an image, enforce verification with Kyverno
                (audit then enforce), observe ArgoCD's own status, then fix it
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `init/README.md` to stand up the cluster, then `QUESTION.md` for the exercise itself.

## Clean up

```bash
kind delete cluster
```
