# Kyverno: Validate, Mutate, and Generate

**What you'll learn:** Kyverno as a YAML-native Kubernetes policy engine — a validate rule, a mutate rule
that auto-fixes a non-compliant Deployment instead of just rejecting it, and a generate rule that
auto-creates a default-deny NetworkPolicy in every new namespace — plus an honest, hands-on comparison
against OPA Gatekeeper.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`.

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
— see also the [`kubernetes-security/cluster-hardening`](../cluster-hardening/) demo (OPA Gatekeeper) and
[`policy-as-code/opa-deep-dive`](../../policy-as-code/opa-deep-dive/) (OPA's other integrations) for the
comparison this demo's Task 4 asks you to make.

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no cluster add-ons yet
start/        — the naive "before" state: a Deployment with a :latest tag and no resource limits
QUESTION.md   — the exercise: a validate policy, a mutate policy, a generate policy, then compare to
                Gatekeeper
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through installing Kyverno and building `complete/`'s three
policies step by step.

## Clean up

```bash
kind delete cluster
```
