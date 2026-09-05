# Kubernetes Cluster Hardening

**What you'll learn:** all four Kubernetes-specific security layers together — least-privilege RBAC,
Pod Security Standards, default-deny NetworkPolicy (with a CNI that actually enforces it), and OPA
Gatekeeper admission control — applied to fix a realistic vulnerable baseline modeled on a real 2026
cluster-compromise incident.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`, `curl`.

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)

**Related cheat sheet:** [opa](https://craftops.msrashed.com/cheatsheets/opa)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer. It's the largest exercise in
this series so far — budget real time.

## Repository structure

```
init/         — kind cluster config (Calico-ready) + namespace bootstrap
start/        — the naive "before" state: a checkout-service Deployment with no hardening, a
                ci-deployer ServiceAccount bound to cluster-admin, and a separate marketing-site
                Deployment used to prove there's no network isolation
QUESTION.md   — the exercise: prove all four problems, then fix them one layer at a time
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through standing up a Calico-backed kind cluster, deploying the
vulnerable baseline, proving each of the four problems, and building `complete/` step by step.

## Clean up

```bash
kind delete cluster
```
