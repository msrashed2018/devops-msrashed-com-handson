# Answer / Walkthrough — Kyverno: Validate, Mutate, and Generate

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — validate policy

```yaml
# complete/policies/disallow-latest-tag.yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: disallow-latest-tag
spec:
  validationFailureAction: Enforce
  rules:
    - name: require-image-tag
      match:
        any:
          - resources:
              kinds: ["Pod"]
      validate:
        message: "Images must not use the ':latest' tag."
        pattern:
          spec:
            containers:
              - image: "!*:latest"
```

Compare this directly to the Gatekeeper `ConstraintTemplate` + `Constraint` pair from the
`cluster-hardening` demo, which needed a separate Rego `violation` rule and a CRD definition just to
express the same check — this is a plain YAML `pattern` match against the resource shape, no separate
policy language at all.

```bash
kubectl apply -f complete/policies/disallow-latest-tag.yaml
kubectl apply -f start/notifier-deployment.yaml
# Error: admission webhook "validate.kyverno.svc-fail" denied the request:
# ... Images must not use the ':latest' tag.
```

## Task 2 — mutate policy

```yaml
# complete/policies/add-default-resources.yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: add-default-resources
spec:
  rules:
    - name: add-defaults
      match:
        any:
          - resources:
              kinds: ["Pod"]
      mutate:
        patchStrategicMerge:
          spec:
            containers:
              - (name): "*"
                resources:
                  +(requests):
                    cpu: "100m"
                    memory: "128Mi"
                  +(limits):
                    cpu: "500m"
                    memory: "256Mi"
```

```bash
kubectl delete clusterpolicy disallow-latest-tag   # so it doesn't block this test
kubectl apply -f complete/policies/add-default-resources.yaml
kubectl apply -f start/notifier-deployment.yaml

kubectl get deployment order-notifier -o jsonpath='{.spec.template.spec.containers[0].resources}'
# {"limits":{"cpu":"500m","memory":"256Mi"},"requests":{"cpu":"100m","memory":"128Mi"}}
```

**This is the concrete difference from a pure validating admission controller:** instead of forcing every
team to remember to add resource limits themselves (and rejecting them if they forget), a platform team
can set a sane, safe default that's automatically applied — the deploy succeeds, and the cluster is still
protected against an unbounded, no-limits container, with zero back-and-forth for the team that forgot.
The `+(requests)` syntax specifically means "add this field only if it doesn't already exist" — a team
that *does* specify its own resource limits keeps them untouched; this only fills a genuine gap.

## Task 3 — generate policy

```yaml
# complete/policies/generate-default-network-policy.yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: generate-default-network-policy
spec:
  rules:
    - name: default-deny-new-namespaces
      match:
        any:
          - resources:
              kinds: ["Namespace"]
      generate:
        apiVersion: networking.k8s.io/v1
        kind: NetworkPolicy
        name: default-deny-all
        namespace: "{{request.object.metadata.name}}"
        synchronize: true
        data:
          spec:
            podSelector: {}
            policyTypes: ["Ingress"]
```

```bash
kubectl apply -f complete/policies/generate-default-network-policy.yaml
kubectl create namespace kyverno-test
kubectl get networkpolicy -n kyverno-test
# NAME                POD-SELECTOR   AGE
# default-deny-all     <none>        2s
```

`synchronize: true` means Kyverno will re-create the generated `NetworkPolicy` if someone later deletes
it — the generated resource stays in sync with the policy's intent on an ongoing basis, not just at
namespace-creation time. This directly automates the exact manual `kubectl apply` step you did by hand in
the `cluster-hardening` demo — every new namespace now starts network-isolated by default, with zero
reliance on a human remembering to apply it.

## Task 4 — Kyverno vs. Gatekeeper, compared honestly

1. **Speed/readability:** Kyverno's policies read almost exactly like the Kubernetes resources they're
   checking — a team already fluent in Kubernetes YAML can write a working `validate` rule in minutes.
   Gatekeeper's Rego, by contrast, requires learning a genuinely separate language with its own syntax
   and evaluation model before writing anything non-trivial.
2. **Something significantly more awkward in Gatekeeper:** the mutate policy from Task 2. Gatekeeper's
   mutation support exists (via separate `Assign`/`AssignMetadata` CRDs, added well after its core
   validation feature) but is a distinctly separate, less mature mechanism from its Rego-based validation
   — Kyverno's `validate`/`mutate`/`generate` all live as rule types inside the *same* `ClusterPolicy`
   resource, a materially simpler mental model for a platform team maintaining many policies of mixed
   types.
3. **A real advantage Gatekeeper/Rego retains:** cross-platform reuse. The exact same Rego evaluation
   engine and, in many cases, genuinely similar policy logic can run against a Terraform plan, a raw
   Kubernetes manifest via Conftest, or a live authorization decision via OPA's server mode — all covered
   directly in the `policy-as-code/opa-deep-dive` demo. Kyverno is Kubernetes-native by design — its
   policies don't transfer to gating a Terraform plan or authorizing a non-Kubernetes microservice's API
   calls the way a Rego policy conceptually can. **The honest, senior-level answer to "which should we
   use" is: Kyverno for fast, YAML-native Kubernetes-specific policy (especially anything needing
   mutation or generation); OPA/Gatekeeper when policy logic needs to be shared or reused across
   Kubernetes AND other systems (IaC, APIs) from one underlying engine.**

## See also

[opa cheat sheet](https://craftops.msrashed.com/cheatsheets/opa) for the Gatekeeper/Rego side of this
comparison.
