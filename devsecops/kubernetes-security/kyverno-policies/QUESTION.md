# Exercise — Kyverno: Validate, Mutate, and Generate

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)'s
admission-controller material, extended beyond OPA Gatekeeper (covered in the
[`kubernetes-security/cluster-hardening`](../cluster-hardening/) demo). Kyverno is Kubernetes-native
policy-as-code written in plain YAML, not Rego — and it does something Gatekeeper structurally can't do
as naturally: **automatically fix** a non-compliant resource instead of only rejecting it.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — install Kyverno and write a validate policy

```bash
kind create cluster
kubectl create -f https://github.com/kyverno/kyverno/releases/download/v1.13.0/install.yaml
kubectl -n kyverno wait --for=condition=available --timeout=180s deployment/kyverno-admission-controller
```

Write `complete/policies/disallow-latest-tag.yaml` — a `ClusterPolicy` rejecting any Pod using an image
ending in `:latest`, in plain YAML (no Rego). Apply it, then attempt to apply `start/notifier-deployment.yaml`
and confirm it's rejected.

## Task 2 — write a MUTATE policy (Kyverno's standout feature)

Instead of just rejecting a Deployment with no resource limits, write
`complete/policies/add-default-resources.yaml` — a `ClusterPolicy` with a `mutate` rule that
**automatically injects** default `resources.requests`/`resources.limits` into any container that
doesn't specify them, rather than failing the deploy at all.

Temporarily remove or disable your Task 1 policy (so the `:latest` tag doesn't block this test), apply
`start/notifier-deployment.yaml` again, and confirm:

```bash
kubectl get deployment order-notifier -o jsonpath='{.spec.template.spec.containers[0].resources}'
```

...now shows resource limits **you never wrote in the original manifest** — Kyverno added them
automatically at admission time.

## Task 3 — write a GENERATE policy

Write `complete/policies/generate-default-network-policy.yaml` — a `ClusterPolicy` with a `generate` rule
that automatically creates a default-deny `NetworkPolicy` in **every new namespace**, the moment it's
created — automating exactly the manual step you did by hand in the `cluster-hardening` demo.

```bash
kubectl create namespace kyverno-test
kubectl get networkpolicy -n kyverno-test
```

Confirm a NetworkPolicy now exists in `kyverno-test` that you never manually created.

## Task 4 — Kyverno vs. Gatekeeper: when would you actually reach for each?

Having now built policies with both tools (Gatekeeper in the `cluster-hardening` demo, Kyverno here),
write down your own answer, specifically:

1. Which felt faster to write and understand, and why?
2. Name one thing Kyverno did in this exercise that would be significantly more awkward to express in
   Gatekeeper/Rego.
3. Name one real advantage Gatekeeper/Rego retains that Kyverno's YAML-native model doesn't — think about
   what OPA can do *beyond* Kubernetes (see the `policy-as-code/opa-deep-dive` demo).

## Acceptance criteria — you're done when:

- [ ] Your validate policy rejects `start/notifier-deployment.yaml` for using `:latest`.
- [ ] With your mutate policy active, deploying the same manifest succeeds AND ends up with resource
  limits it never specified.
- [ ] A brand-new namespace automatically gets a default-deny NetworkPolicy, with zero manual step.
- [ ] You have written, specific answers to all three of Task 4's comparison questions.
