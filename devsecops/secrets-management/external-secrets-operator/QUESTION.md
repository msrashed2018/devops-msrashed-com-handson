# Exercise — Syncing Vault into Kubernetes with External Secrets Operator

**Covers:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
— specifically the "Secrets Across Multi-Pipeline and Multi-Cloud Architectures" idea (every consumer
holds a *reference*, never a *copy*), applied here to Kubernetes natively instead of multiple CI
platforms. This demo assumes you've done [`secrets-management/vault-dynamic-secrets`](../vault-dynamic-secrets/)
first.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — stand up Vault in-cluster and write a secret

```bash
kind create cluster
kubectl apply -f init/vault-dev.yaml
kubectl -n vault-system wait --for=condition=available --timeout=120s deployment/vault

kubectl -n vault-system exec deploy/vault -- vault kv put secret/checkout/db-credentials \
  password=v1-original-password
```

## Task 2 — create the naive, manually-copied Secret (the "before" state)

Follow `start/README.md`'s instructions to manually create a Kubernetes Secret by copy-pasting the value.

## Task 3 — install External Secrets Operator and sync Vault properly

```bash
helm repo add external-secrets https://charts.external-secrets.io
helm install external-secrets external-secrets/external-secrets \
  --namespace external-secrets --create-namespace
kubectl -n external-secrets wait --for=condition=available --timeout=120s deployment/external-secrets
```

Write `complete/secret-store.yaml` — a `SecretStore` in the `checkout` namespace pointing at the
in-cluster Vault, authenticating via Vault's **Kubernetes auth method** (the same mechanism named as the
"next step" in the `vault-dynamic-secrets` demo — you're now actually building it):

```bash
kubectl -n vault-system exec deploy/vault -- sh -c '
  vault auth enable kubernetes
  vault write auth/kubernetes/config kubernetes_host="https://kubernetes.default.svc"
  vault policy write checkout-policy - <<EOF
path "secret/data/checkout/*" {
  capabilities = ["read"]
}
EOF
  vault write auth/kubernetes/role/checkout-service \
    bound_service_account_names=checkout-sa \
    bound_service_account_namespaces=checkout \
    policies=checkout-policy \
    ttl=1h
'
```

Then write `complete/external-secret.yaml` — an `ExternalSecret` referencing that `SecretStore`, syncing
`secret/checkout/db-credentials`'s `password` field into a real Kubernetes `Secret` named
`checkout-notifier-db-synced`, with a short `refreshInterval` (e.g. `30s`, so Task 4's test doesn't
require a long wait).

```bash
kubectl get secret checkout-notifier-db-synced -n checkout -o jsonpath='{.data.password}' | base64 -d
```

Confirm it matches the value you wrote into Vault.

## Task 4 — prove the actual point: rotation, without touching Kubernetes at all

```bash
kubectl -n vault-system exec deploy/vault -- vault kv put secret/checkout/db-credentials \
  password=v2-rotated-password

sleep 35   # past your refreshInterval

kubectl get secret checkout-notifier-db-synced -n checkout -o jsonpath='{.data.password}' | base64 -d
```

Confirm the Kubernetes Secret **updated itself**, with zero `kubectl` command touching it directly. Now
check the Task 2 manually-created Secret:

```bash
kubectl get secret checkout-notifier-db -n checkout -o jsonpath='{.data.DB_PASSWORD}' | base64 -d
```

Confirm it's **still the old, stale value** — silently, with nothing anywhere indicating it's now wrong.
Write down why "silently stale" is a worse failure mode than "obviously missing."

## Task 5 — ESO-synced Secret vs. an app fetching directly from Vault (hvac)

You've now built both patterns: `vault-dynamic-secrets` had the **application itself** call Vault's API
directly (via `hvac`) to get a **dynamic**, auto-expiring credential. This demo has **ESO** sync a
**static** KV value into a normal Kubernetes `Secret` the app just reads like any other env var, with zero
Vault-awareness in the application code at all. Write your own comparison: what does each approach give
up, and when would you reach for which?

## Acceptance criteria — you're done when:

- [ ] `complete/secret-store.yaml` authenticates to Vault via its Kubernetes auth method (not a static
  token).
- [ ] `complete/external-secret.yaml` produces a real, correctly-valued Kubernetes Secret.
- [ ] Rotating the value in Vault directly updates the synced Secret with zero manual Kubernetes step.
- [ ] You've confirmed the manually-created Secret from Task 2 does NOT update, and written down why
  that's a worse failure mode than a missing secret.
- [ ] You have a specific written comparison for Task 5, not a restatement of "ESO is easier."
