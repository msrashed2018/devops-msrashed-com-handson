# OPA Deep Dive: One Policy Engine, Three Integration Patterns

**What you'll learn:** Open Policy Agent (OPA) as a general-purpose policy engine — not just the
Kubernetes-admission-control tool most tutorials stop at. This demo covers `opa eval` against a
Terraform plan, Conftest against Kubernetes YAML and a Dockerfile, and OPA running as a standalone
authorization microservice (the pattern Netflix, Atlassian, and Yelp run in production to decouple
authorization from application code).

**Prerequisites:** [`opa` CLI](https://www.openpolicyagent.org/docs/latest/#running-opa), [`conftest`](https://www.conftest.dev/install/), Terraform CLI, Python 3.11+, `pip`, `curl`, `jq`.

**Related tutorial:** [Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)
(security as code) and [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
(admission control — see also the [`kubernetes-security/cluster-hardening`](../../kubernetes-security/cluster-hardening/) demo for OPA Gatekeeper specifically)

**Related cheat sheet:** [opa](https://craftops.msrashed.com/cheatsheets/opa)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only: the orders-api skeleton, no policy anywhere yet
start/        — the naive "before" state: an insecure Terraform config (public S3 bucket, open SSH
                security group), an insecure K8s Deployment + Dockerfile, and an orders-api with
                NO authorization at all
QUESTION.md   — the exercise: three OPA integration patterns, in order
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through all three integration patterns and building `complete/`
step by step.

## Clean up

```bash
pkill -f "opa run" 2>/dev/null || true
pkill -f "orders_api.py" 2>/dev/null || true
rm -f start/tfplan.binary start/tfplan.json
rm -rf start/.terraform start/.terraform.lock.hcl
```
