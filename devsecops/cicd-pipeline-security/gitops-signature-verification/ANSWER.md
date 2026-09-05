# Answer / Walkthrough — Capstone: Enforcing Signature Verification at GitOps Deploy Time

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 3 — the Kyverno policy, audit mode first

```yaml
# complete/policies/verify-checkout-signature.yaml
apiVersion: kyverno.io/v1
kind: ClusterPolicy
metadata:
  name: verify-checkout-signature
spec:
  validationFailureAction: Audit   # start here — see Task 4 for Enforce
  webhookTimeoutSeconds: 30
  rules:
    - name: verify-signature
      match:
        any:
          - resources:
              kinds: ["Pod"]
              namespaces: ["checkout"]
      verifyImages:
        - imageReferences:
            - "*"
          attestors:
            - entries:
                - keys:
                    publicKeys: |-
                      -----BEGIN PUBLIC KEY-----
                      <contents of your cosign.pub>
                      -----END PUBLIC KEY-----
```

**Why start in `Audit` mode, specifically, rather than going straight to `Enforce`:** this is a deliberate, real rollout practice, not caution for its own sake — a cluster that's been running unsigned images for any length of time (which describes essentially every cluster the first time this kind of policy is introduced) will have existing workloads that immediately fail a brand-new enforcement rule. Audit mode surfaces exactly what *would* break, via `PolicyReport` objects you can review deliberately, before flipping to `Enforce` and having those workloads actually stop being schedulable. Skipping straight to enforce is how a well-intentioned security control turns into an unplanned outage.

```bash
kubectl get policyreport -n checkout -o jsonpath='{.items[0].results}'
```

Expect a `fail` result naming `checkout-service`'s pod and the specific reason (no valid signature found for the configured public key) — visible, but not yet blocking anything.

## Task 4 — enforce mode, and what ArgoCD's status actually shows

After switching to `validationFailureAction: Enforce` and deleting the pod to force a recreation attempt, the ReplicaSet controller repeatedly tries to create a new pod and Kyverno's admission webhook rejects every attempt — `kubectl get pods` will show the Deployment stuck with zero ready replicas, and `kubectl describe replicaset` will show the actual admission-denial error from Kyverno directly.

**What ArgoCD's own status shows:** ArgoCD reports the `checkout-service` `Application` as **`Synced`** (the manifests in git *were* successfully applied to the cluster — that's literally all "Synced" means) but **`Degraded`** or **`Progressing`** indefinitely for health status, because the underlying Deployment never reaches its desired replica count. **The specific, important thing to write down:** ArgoCD ran zero verification logic of its own at any point — it did exactly what GitOps tools are designed to do, faithfully apply what's in git. **The actual enforcement boundary in this architecture is the Kubernetes API server's admission chain (Kyverno), not the GitOps tool** — this is the precise, concrete answer to "where does real enforcement live": not in the deployment tool, but in the cluster itself, refusing to run what it's told to run. This is exactly why the research behind this demo names two valid integration points (an ArgoCD `PreSync` hook running `cosign verify` directly, or a cluster-side admission controller) as genuinely different, complementary layers — a `PreSync` hook gives fast feedback inside the ArgoCD UI itself, while the admission-controller layer (what this exercise builds) provides the actual, structural guarantee that holds regardless of how a bad manifest reached the cluster — a compromised GitOps repo, a manual `kubectl apply` bypassing ArgoCD entirely, or a mistake, all hit the same wall.

## Task 5 — the fix

```yaml
# complete/manifests/deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: checkout-service
  namespace: checkout
spec:
  replicas: 1
  selector:
    matchLabels: {app: checkout-service}
  template:
    metadata:
      labels: {app: checkout-service}
    spec:
      containers:
        - name: checkout-service
          image: <your-registry>/checkout-service:signed
```

```yaml
# complete/argocd-app.yaml — same as start/argocd-app.yaml, path updated
spec:
  source:
    path: devsecops/cicd-pipeline-security/gitops-signature-verification/complete/manifests
```

```bash
kubectl apply -f complete/argocd-app.yaml
kubectl get pods -n checkout -w
```

The pod now schedules successfully — Kyverno's `verifyImages` rule checks the image's cosign signature against your configured public key at admission time, finds a valid match, and allows it through.

**The full defense-in-depth picture this capstone demonstrates, tying the whole series together:** the `full-devsecops-pipeline` capstone's `policy-gate` job verifies a signature *before* a CI pipeline ever hands an artifact to a deploy step — the first checkpoint. This demo adds the second, independent checkpoint, enforced by the cluster itself regardless of how an image reference actually reached it. **Neither checkpoint alone is sufficient** — a CI-only check can be bypassed by anyone with direct `kubectl`/GitOps-repo access; a cluster-only check catches a bad deploy but only after CI has already done (or skipped) its own work. Together, they're the concrete, hands-on realization of "defense in depth" as an actual architecture, not just a phrase.

## See also

[opa cheat sheet](https://craftops.msrashed.com/cheatsheets/opa) and [cosign cheat sheet](https://craftops.msrashed.com/cheatsheets/cosign), and the [`cicd-delivery/gitops-argocd`](../../../cicd-delivery/gitops-argocd/) examples this demo's ArgoCD setup reuses.
