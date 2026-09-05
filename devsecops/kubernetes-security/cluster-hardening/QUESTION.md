# Exercise — Kubernetes Cluster Hardening (RBAC + Pod Security + NetworkPolicy + OPA Gatekeeper)

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
— all four Kubernetes-specific security layers, combined into one realistic cluster hardening pass.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step. This is the
biggest exercise in the series so far — budget real time for it.

## Why this matters (a real incident, not a theoretical exercise)

In a documented February 2026 incident, a European fintech suffered a **complete cluster compromise**
after an attacker exploited a vulnerable dependency to gain remote code execution in a staging pod. That
pod's **default ServiceAccount had `get secrets` permission across all namespaces** — the attacker
extracted database credentials, API keys, and TLS certificates within **4 minutes**. Industry research on
production clusters puts the *average* time from initial pod compromise to full cluster-admin access at
roughly **3.2 minutes** when RBAC is over-permissive. `start/` reproduces the exact shape of this: an
over-privileged CI ServiceAccount, a workload with no hardening at all, and zero network isolation.

## Task 1 — stand up a cluster where NetworkPolicy actually works

```bash
kind create cluster --config init/kind-config.yaml
kubectl apply -f init/namespaces.yaml

# Install Calico — kind's default CNI (kindnet) does NOT enforce
# NetworkPolicy at all; a policy would apply successfully and silently do
# nothing without this step
kubectl apply -f https://raw.githubusercontent.com/projectcalico/calico/v3.28.0/manifests/calico.yaml
kubectl -n kube-system wait --for=condition=ready pod -l k8s-app=calico-node --timeout=180s
```

## Task 2 — deploy the vulnerable baseline and prove each problem

```bash
kubectl apply -f start/checkout-deployment.yaml
kubectl apply -f start/ci-deployer-rbac.yaml
kubectl apply -f start/marketing-site-deployment.yaml
```

**Prove the RBAC problem:**

```bash
kubectl auth can-i --list --as=system:serviceaccount:checkout:ci-deployer
kubectl auth can-i delete secrets --as=system:serviceaccount:checkout:ci-deployer -A
kubectl auth can-i create clusterrolebindings --as=system:serviceaccount:checkout:ci-deployer
```

Confirm the ServiceAccount can do essentially anything, cluster-wide — not just deploy the one
Deployment it should need to manage.

**Prove the network-isolation problem:**

```bash
kubectl -n marketing-site run curler --rm -it --image=curlimages/curl --restart=Never -- \
  curl -s -o /dev/null -w "%{http_code}\n" http://checkout-service.checkout.svc.cluster.local
```

Confirm you get a real `200` response — a workload in the low-risk `marketing-site` namespace can freely
reach `checkout`'s Service, with zero restriction, exactly as the tutorial's default-Kubernetes-network
diagram describes.

**Prove the pod-privilege problem:**

```bash
kubectl -n checkout get deployment checkout-service -o jsonpath='{.spec.template.spec.containers[0].image}'
# note the :latest tag
kubectl -n checkout exec deploy/checkout-service -- whoami
```

## Task 3 — build `complete/`: fix all four layers

1. **RBAC**: replace the `cluster-admin` binding with a namespace-scoped `Role`/`RoleBinding` granting
   `ci-deployer` only `get`/`list`/`update`/`patch` on `deployments` in the `checkout` namespace —
   nothing on secrets, nothing cluster-wide. Verify with `kubectl auth can-i`.
2. **Pod Security Standards**: label the `checkout` namespace with the `restricted` Pod Security
   Standard, and update the Deployment's `securityContext` (`runAsNonRoot`, `allowPrivilegeEscalation:
   false`, `capabilities: drop: [ALL]`, `readOnlyRootFilesystem: true`) so it actually complies —
   confirm a non-compliant pod spec is now **rejected at admission time**, not just flagged after the
   fact.
3. **NetworkPolicy**: apply a default-deny policy for the `checkout` namespace, then an explicit allow
   rule permitting only a specific, named source (not `marketing-site`) to reach it. Re-run Task 2's
   `curl` test from `marketing-site` and confirm it now **fails** (times out or connection refused).
4. **OPA Gatekeeper**: install Gatekeeper, define a `ConstraintTemplate` + `Constraint` disallowing the
   `:latest` image tag cluster-wide, then attempt to `kubectl apply` a Deployment using `:latest` and
   confirm the API server **rejects it outright** with Gatekeeper's policy-violation message — this is
   "security as code" enforced automatically, not a scan that runs after the fact.

## Task 4 — verify the full picture

```bash
kubectl auth can-i delete secrets --as=system:serviceaccount:checkout:ci-deployer -A
# no

kubectl -n marketing-site run curler --rm -it --image=curlimages/curl --restart=Never -- \
  curl -s -m 3 -o /dev/null -w "%{http_code}\n" http://checkout-service.checkout.svc.cluster.local
# should time out / fail, not 200

kubectl apply -f - <<'EOF'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: test-latest-tag
  namespace: checkout
spec:
  replicas: 1
  selector:
    matchLabels: {app: test-latest-tag}
  template:
    metadata:
      labels: {app: test-latest-tag}
    spec:
      containers:
        - name: test
          image: nginx:latest
EOF
# should be REJECTED by Gatekeeper
```

## Acceptance criteria — you're done when:

- [ ] Task 2's three "prove the problem" commands show the vulnerable behavior with your own eyes.
- [ ] `kubectl auth can-i delete secrets --as=system:serviceaccount:checkout:ci-deployer -A` returns `no`
  after your fix.
- [ ] A non-compliant pod spec is rejected at admission by the `restricted` Pod Security Standard.
- [ ] The cross-namespace `curl` from `marketing-site` fails after your NetworkPolicy is applied.
- [ ] Attempting to deploy a `:latest`-tagged image is rejected by your Gatekeeper constraint.
