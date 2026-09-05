# Whole-Cluster Scanning with `trivy k8s`

**What you'll learn:** scanning an entire live cluster — vulnerabilities, misconfigurations, RBAC, and exposed secrets — with one `trivy k8s cluster` command, mapping findings to the CIS Kubernetes Benchmark, and why this scales dramatically better than a per-image, per-manifest manual approach.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`, the [Trivy CLI](https://trivy.dev/latest/getting-started/installation/).

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security) — see also [`container-security/image-scanning-and-hardening`](../../container-security/image-scanning-and-hardening/) (single-image scanning) and [`kubernetes-security/kube-bench-cis-scan`](../kube-bench-cis-scan/) (the control-plane/node half of the same CIS benchmark this demo covers from the workload/RBAC side).

**Related cheat sheet:** [trivy](https://craftops.msrashed.com/cheatsheets/trivy)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, nothing deployed yet
start/        — the naive "before" state: four real, distinct problems (vulnerable image,
                unhardened pod, secret-shaped ConfigMap value, cluster-admin RBAC binding) spread
                across two namespaces
QUESTION.md   — the exercise: whole-cluster scan, compliance mapping, the per-artifact-vs-whole-cluster
                math, then fix and schedule
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through standing up the cluster, the whole-cluster scan, and building `complete/` step by step.

## Clean up

```bash
kind delete cluster
```
