# Multi-Cloud GitOps Bridge

**What you'll learn:** the GitOps Bridge pattern — splitting **workloads** (cloud-agnostic, deployed
identically everywhere) from **addons** (cloud-specific config, selected by cluster metadata) so one
repo drives clusters across multiple clouds without an if/else per cloud anywhere in the manifests.
Simulated locally with two k3d clusters standing in for "AWS" and "GCP."

**Prerequisites:** [k3d](https://k3d.io/), `kubectl`, the [`argocd` CLI](https://argo-cd.readthedocs.io/en/stable/cli_installation/).

**Related tutorial:** [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive)

## Repository structure

```
init/         — argocd-namespace.yaml: the hub cluster's ArgoCD namespace
start/        — the "before" state: one hand-written Application per cloud (aws-app.yaml,
                gcp-app.yaml) — no addon/workload split, doesn't scale to a 3rd cloud
complete/
  workload/               — cloud-agnostic app, identical on every cluster
  addons/{aws,gcp}/        — cloud-specific config (stands in for a real addon like an ingress
                              controller or external-dns — real cloud provisioning is out of scope
                              for a local demo, the PATTERN is what matters)
  workload-appset.yaml     — Cluster generator, fans workload/ to every registered cluster
  addons-appset.yaml       — Cluster generator using the cluster's `cloud` LABEL to pick
                              addons/{{values.cloud}}/ — this is the actual "bridge": cluster
                              metadata selects config, not a hardcoded per-cloud branch
```

## Run it

```bash
# 1. Two clusters simulating two clouds, plus the hub running ArgoCD
k3d cluster create hub
k3d cluster create cloud-aws-demo
k3d cluster create cloud-gcp-demo

kubectl config use-context k3d-hub
kubectl apply -f init/argocd-namespace.yaml
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd wait --for=condition=available --timeout=180s deployment/argocd-server

kubectl -n argocd port-forward svc/argocd-server 8080:443 &
ARGOCD_PW=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)
argocd login localhost:8080 --username admin --password "$ARGOCD_PW" --insecure

# 2. Register both "cloud" clusters, each labeled with WHICH cloud it is —
#    this label is what addons-appset.yaml reads via {{values.cloud}}
argocd cluster add k3d-cloud-aws-demo --yes
argocd cluster add k3d-cloud-gcp-demo --yes
kubectl -n argocd label secret -l argocd.argoproj.io/secret-type=cluster,argocd.argoproj.io/cluster-name=k3d-cloud-aws-demo gitops-demo=true cloud=aws
kubectl -n argocd label secret -l argocd.argoproj.io/secret-type=cluster,argocd.argoproj.io/cluster-name=k3d-cloud-gcp-demo gitops-demo=true cloud=gcp

# 3. Apply BOTH ApplicationSets
kubectl apply -f complete/workload-appset.yaml
kubectl apply -f complete/addons-appset.yaml

# 4. Watch ArgoCD fan out: 2 workload Applications + 2 addon Applications, auto-discovered
kubectl -n argocd get applications -w

# 5. Confirm each cloud got the SAME workload but DIFFERENT addon config
kubectl --context k3d-cloud-aws-demo -n hello-gitops get cm cloud-addon-config -o jsonpath='{.data.load-balancer-type}'; echo   # nlb
kubectl --context k3d-cloud-gcp-demo -n hello-gitops get cm cloud-addon-config -o jsonpath='{.data.load-balancer-type}'; echo   # gclb
```

### Comparing against `start/` (optional)

Apply `start/aws-app.yaml` and `start/gcp-app.yaml` instead — there's no addon/workload split, and
adding Azure means writing a third full Application by hand. `complete/`'s two ApplicationSets need
zero new YAML for a 3rd cloud, only a 3rd `addons/<cloud>/` directory and a labeled cluster.

## Clean up

```bash
kill %1
k3d cluster delete hub cloud-aws-demo cloud-gcp-demo
```
