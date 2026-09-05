# Answer / Walkthrough — Kubernetes Cluster Hardening

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 2 — what the baseline actually proves

- `kubectl auth can-i --list --as=system:serviceaccount:checkout:ci-deployer` prints a long list of
  every verb on every resource, because `cluster-admin` grants exactly that — it's Kubernetes' built-in
  "can do anything, anywhere" ClusterRole. `can-i delete secrets -A` returns `yes`: this ServiceAccount
  could read or delete **every secret in every namespace**, not just its own — exactly the shape of the
  real February 2026 incident cited in `QUESTION.md`.
- The `curl` from `marketing-site` returns `200` because Kubernetes' default is **allow all pod-to-pod
  traffic, cluster-wide**, with no NetworkPolicy resources present at all — a namespace boundary alone
  provides zero network isolation on its own.
- `whoami` inside the `checkout-service` pod returns `root`, because the Deployment spec never sets a
  `securityContext` at all — Kubernetes doesn't default to a restricted user on your behalf.

## Task 3.1 — RBAC fix

```yaml
# complete/ci-deployer-rbac.yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: ci-deployer
  namespace: checkout
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: deployer-role
  namespace: checkout
rules:
  - apiGroups: ["apps"]
    resources: ["deployments"]
    verbs: ["get", "list", "update", "patch"]
  - apiGroups: [""]
    resources: ["pods"]
    verbs: ["get", "list"]
  # deliberately NOT granting anything on secrets, and nothing cluster-wide
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ci-deployer-binding
  namespace: checkout
subjects:
  - kind: ServiceAccount
    name: ci-deployer
    namespace: checkout
roleRef:
  kind: Role
  name: deployer-role
  apiGroup: rbac.authorization.k8s.io
```

```bash
kubectl delete clusterrolebinding ci-deployer-cluster-admin
kubectl apply -f complete/ci-deployer-rbac.yaml
kubectl auth can-i delete secrets --as=system:serviceaccount:checkout:ci-deployer -A
# no
kubectl auth can-i update deployments --as=system:serviceaccount:checkout:ci-deployer -n checkout
# yes
```

**A compromised `ci-deployer` token is now contained to exactly one namespace, one resource type, and a
narrow verb set** — a materially different incident than the February 2026 case, where the same class of
compromise led to a full-cluster secrets dump in minutes.

## Task 3.2 — Pod Security Standards fix

```bash
kubectl label namespace checkout \
  pod-security.kubernetes.io/enforce=restricted \
  pod-security.kubernetes.io/audit=restricted
```

```yaml
# complete/checkout-deployment.yaml (relevant excerpt)
spec:
  template:
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: checkout-service
          image: nginxdemos/hello:1.6.0   # pinned, not :latest
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities:
              drop: ["ALL"]
```

Applying a pod spec **without** this `securityContext` against the now-`restricted`-labeled namespace is
rejected immediately at admission — `kubectl apply` returns an error naming exactly which restricted-tier
rule the spec violates, before the pod is ever scheduled. This is a materially different failure mode
than a scanner flagging it after deployment: the cluster itself refuses to run it at all.

## Task 3.3 — NetworkPolicy fix

```yaml
# complete/checkout-network-policy.yaml
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: checkout-default-deny
  namespace: checkout
spec:
  podSelector: {}
  policyTypes: ["Ingress"]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: checkout-allow-from-api-gateway
  namespace: checkout
spec:
  podSelector:
    matchLabels:
      app: checkout-service
  policyTypes: ["Ingress"]
  ingress:
    - from:
        - podSelector:
            matchLabels:
              app: api-gateway
      ports:
        - protocol: TCP
          port: 80
```

The first policy (`podSelector: {}` with no `ingress` rules) makes the namespace **default-deny** for all
inbound traffic. The second policy then explicitly allows only pods labeled `app: api-gateway` — not
`marketing-site`, which was never a legitimate caller. Re-running the exact same `curl` from
`marketing-site` now fails (connection refused/timeout) — the workload's traffic is denied by default,
and it was never added to the explicit allow list.

## Task 3.4 — OPA Gatekeeper fix

```bash
kubectl apply -f https://raw.githubusercontent.com/open-policy-agent/gatekeeper/v3.17.1/deploy/gatekeeper.yaml
kubectl -n gatekeeper-system wait --for=condition=available --timeout=180s deployment/gatekeeper-controller-manager
```

```yaml
# complete/gatekeeper-no-latest-tag.yaml
apiVersion: templates.gatekeeper.sh/v1
kind: ConstraintTemplate
metadata:
  name: k8sdisallowedtags
spec:
  crd:
    spec:
      names:
        kind: K8sDisallowedTags
  targets:
    - target: admission.k8s.gatekeeper.sh
      rego: |
        package k8sdisallowedtags
        violation[{"msg": msg}] {
          image := input.review.object.spec.template.spec.containers[_].image
          endswith(image, ":latest")
          msg := sprintf("image '%v' uses the disallowed ':latest' tag", [image])
        }
---
apiVersion: constraints.gatekeeper.sh/v1beta1
kind: K8sDisallowedTags
metadata:
  name: no-latest-tag
spec:
  match:
    kinds:
      - apiGroups: ["apps"]
        kinds: ["Deployment"]
```

Attempting `kubectl apply` on a Deployment using `nginx:latest` after this is applied is rejected
**synchronously, at the `kubectl apply` call itself** — the API server returns an admission-webhook
error naming the exact policy violated, and the object is never created. This is the tutorial's "security
as code" idea made completely concrete: the rule from a wiki page ("please don't use `:latest`") is now
mechanically, automatically enforced on every single deployment attempt, cluster-wide, with zero reliance
on a human remembering to check or a scanner catching it after the fact.

## Task 4 — the full verification, all four layers together

Running Task 4's three commands after all fixes should show: RBAC denying secret access, the network
call failing, and the `:latest` deployment being rejected — each one independently, and each one
demonstrating a materially smaller blast radius than the `start/` baseline for the exact same category of
compromise described in the real February 2026 incident.

## See also

[opa cheat sheet](https://craftops.msrashed.com/cheatsheets/opa) for Rego syntax reference.

## Clean up

```bash
kind delete cluster
```
