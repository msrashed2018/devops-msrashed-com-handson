# Multi-Cluster Hub-and-Spoke

**What you'll learn:** the Hub-and-Spoke architecture — ArgoCD runs on ONE management ("hub") cluster
and registers other ("spoke") clusters as remote targets, then an `ApplicationSet` with a **Cluster
generator** fans one workload out to every registered cluster automatically, no per-cluster YAML.

**Prerequisites:** [k3d](https://k3d.io/), `kubectl`, the [`argocd` CLI](https://argo-cd.readthedocs.io/en/stable/cli_installation/) (required for this one — cluster registration).

**Related tutorial:** [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive)

## Repository structure

```
init/         — argocd-namespace.yaml: the hub cluster's ArgoCD namespace, nothing else yet
start/        — the "before" state: one hand-written Application per cluster (hub-app.yaml,
                spoke1-app.yaml) — doesn't scale past a handful of clusters
complete/     — applicationset.yaml (the Cluster generator — the actual fix) + workload/ (the
                manifests it fans out to every registered cluster)
```

## Run it

```bash
# 1. Create two clusters: the hub (runs ArgoCD) and one spoke (a remote target)
k3d cluster create hub
k3d cluster create spoke1

# 2. Install ArgoCD on the hub only
kubectl config use-context k3d-hub
kubectl apply -f init/argocd-namespace.yaml
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd wait --for=condition=available --timeout=180s deployment/argocd-server

# 3. Log the argocd CLI into the hub (port-forward + admin password)
kubectl -n argocd port-forward svc/argocd-server 8080:443 &
ARGOCD_PW=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
argocd login localhost:8080 --username admin --password "$ARGOCD_PW" --insecure

# 4. Register spoke1 with ArgoCD, and label BOTH clusters so the Cluster
#    generator's selector (gitops-demo: "true") matches them
argocd cluster add k3d-spoke1 --yes
kubectl -n argocd label secret -l argocd.argoproj.io/secret-type=cluster gitops-demo=true --all
# the hub's own "in-cluster" target isn't a Secret by default — add it explicitly if you want the
# workload on the hub too: argocd cluster add k3d-hub --yes  (then label it the same way)

# 5. Apply the ApplicationSet — this is the ENTIRE fan-out step
kubectl apply -f complete/applicationset.yaml

# 6. Watch it create one Application per registered, labeled cluster
kubectl -n argocd get applications -w
# expect hello-gitops-spoke1 (and hello-gitops-in-cluster if you labeled the hub too)

# 7. Confirm the workload actually landed on the spoke cluster
kubectl --context k3d-spoke1 -n hello-gitops get pods
```

### Comparing against `start/` (optional)

Apply `start/hub-app.yaml` and `start/spoke1-app.yaml` by hand instead — notice you'd need a third,
near-identical file for every additional spoke. The Cluster generator in `complete/` needs zero new
YAML for a 3rd, 4th, or 10th spoke — just register and label the cluster.

## Clean up

```bash
kill %1   # stop the port-forward from step 3
k3d cluster delete hub spoke1
```
