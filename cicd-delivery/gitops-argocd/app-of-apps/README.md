# Multi-Environment App-of-Apps

**What you'll learn:** how the App-of-Apps pattern plus per-environment Kustomize overlays solves
dev/staging/prod promotion — one root `Application` manages three child `Application`s, each pointing
at the same base manifests with environment-specific overrides. Production is deliberately gated behind
a manual sync, demonstrating a real promotion checkpoint.

**Prerequisites:** [k3d](https://k3d.io/) (or kind), `kubectl`, the [`argocd` CLI](https://argo-cd.readthedocs.io/en/stable/cli_installation/) (optional — the ArgoCD UI/`kubectl` work fine without it), `git`.

**Related tutorial:** [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive)

## Repository structure

```
init/         — argocd-namespace.yaml only: nothing is built yet, ArgoCD isn't even installed
start/        — the "before" state: one flat Deployment/Service/ConfigMap + one ArgoCD Application.
                No environment concept — adding staging/prod would mean copy-pasting this whole
                directory twice, with all the drift risk that implies.
complete/     — the pattern: base/ (shared manifests) + environments/{dev,staging,prod}/ (Kustomize
                overlays with per-env replica count + content) + apps/ (one child Application per
                environment) + root-app.yaml (the App-of-Apps root that discovers apps/ automatically)
```

## Run it

```bash
# 1. Create a local cluster and install ArgoCD
k3d cluster create gitops-demo
kubectl apply -f init/argocd-namespace.yaml
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd wait --for=condition=available --timeout=180s deployment/argocd-server

# 2. Apply the App-of-Apps root — this ONE object creates every environment's Application
kubectl apply -f complete/root-app.yaml

# 3. Watch ArgoCD discover and sync the child apps (dev/staging auto-sync; prod waits)
kubectl -n argocd get applications -w
# ctrl-c once hello-gitops-dev and hello-gitops-staging show Synced/Healthy

# 4. Confirm each environment actually got its own content + replica count
kubectl -n hello-gitops-dev get deploy hello-gitops -o jsonpath='{.spec.replicas}'; echo
kubectl -n hello-gitops-staging get deploy hello-gitops -o jsonpath='{.spec.replicas}'; echo

# 5. Promote to prod — this is the manual gate: nothing reaches prod until you run this
argocd app sync hello-gitops-prod   # or: kubectl patch application hello-gitops-prod -n argocd --type merge -p '{"operation":{"sync":{}}}'
kubectl -n hello-gitops-prod get deploy hello-gitops -o jsonpath='{.spec.replicas}'; echo   # 3

# 6. Port-forward any environment to see its content
kubectl -n hello-gitops-dev port-forward svc/hello-gitops 8080:80
# open http://localhost:8080 — the page says "environment: dev"
```

### Comparing against `start/` (optional)

Want to see the pain point this pattern solves first? Apply `start/argocd-app.yaml` instead of
`complete/root-app.yaml` and look at the single, hardcoded manifest set — there's no way to represent
"staging" or "prod" without literally duplicating every file.

## Clean up

```bash
k3d cluster delete gitops-demo
```
