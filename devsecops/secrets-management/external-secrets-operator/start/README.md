The "before" state here isn't broken application code — it's a broken **process**: a Kubernetes Secret
created once, by hand, by copy-pasting a value out of Vault's UI/CLI.

```bash
kubectl create namespace checkout
kubectl create secret generic checkout-notifier-db \
  --namespace checkout \
  --from-literal=DB_PASSWORD=checkout_app_static_password
```

This works, today. See `QUESTION.md` for why it silently drifts out of sync the moment anyone rotates
the real value in Vault — and why that's a materially different (and much worse) failure mode than an
outright missing secret, because nothing about it *looks* broken until it's used.
