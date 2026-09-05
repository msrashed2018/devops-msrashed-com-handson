# CIS Kubernetes Benchmark with kube-bench

**What you'll learn:** auditing a real cluster's control-plane, node, and policy configuration against
the CIS Kubernetes Benchmark with kube-bench, fixing a real finding via kind's config-patching mechanism,
and — the real point of this exercise — exactly where the Kubernetes shared responsibility line falls
between self-managed and managed (EKS/GKE/AKS) clusters.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), Docker, `kubectl`.

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
and [Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)
(Shared Responsibility Model)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — a plain kind cluster config, no hardening yet
start/        — no synthetic app — the "before" state is the default kind cluster's own real,
                out-of-the-box CIS Benchmark failures
QUESTION.md   — the exercise: run kube-bench, triage real findings, fix one, connect to shared
                responsibility
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through the kind-specific way to run kube-bench and building
`complete/` step by step.

## Clean up

```bash
kind delete cluster
```
