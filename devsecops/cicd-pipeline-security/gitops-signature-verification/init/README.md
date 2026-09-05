Bootstrap: `kind create cluster`, install ArgoCD and Kyverno, nothing enforced yet.

```bash
kind create cluster
kubectl create namespace argocd
kubectl apply -n argocd --server-side --force-conflicts -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml
kubectl -n argocd wait --for=condition=available --timeout=180s deployment/argocd-server

kubectl create -f https://github.com/kyverno/kyverno/releases/download/v1.13.0/install.yaml
kubectl -n kyverno wait --for=condition=available --timeout=180s deployment/kyverno-admission-controller

kubectl create namespace checkout
```

See `start/` for the naive, unverified GitOps deployment this demo hardens.
