# Syncing Vault into Kubernetes with External Secrets Operator

**What you'll learn:** syncing a Vault secret into a real Kubernetes Secret with External Secrets
Operator, authenticating via Vault's Kubernetes auth method, proving live rotation propagates
automatically with zero manual step, and a direct, hands-on comparison against an application fetching
credentials from Vault itself.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`, `helm`. Do
[`secrets-management/vault-dynamic-secrets`](../vault-dynamic-secrets/) first — this demo builds directly
on it.

**Related tutorial:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — a Vault dev-mode server running in-cluster (Deployment + Service), so both the app
                namespace and External Secrets Operator can reach it via normal in-cluster DNS
start/        — the naive "before" process: a Kubernetes Secret created once by hand, copy-pasted from
                Vault — see start/README.md for why this silently drifts
QUESTION.md   — the exercise: install ESO, sync Vault properly, prove rotation propagates automatically,
                then compare against direct application integration
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through standing up Vault in-cluster, installing ESO, and
building `complete/` step by step.

## Clean up

```bash
kind delete cluster
```
