# Answer / Walkthrough — Syncing Vault into Kubernetes with External Secrets Operator

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 3 — the SecretStore and ExternalSecret

```yaml
# complete/secret-store.yaml
apiVersion: external-secrets.io/v1beta1
kind: SecretStore
metadata:
  name: vault-backend
  namespace: checkout
spec:
  provider:
    vault:
      server: "http://vault.vault-system.svc.cluster.local:8200"
      path: "secret"
      version: "v2"
      auth:
        kubernetes:
          mountPath: "kubernetes"
          role: "checkout-service"
          serviceAccountRef:
            name: "checkout-sa"
```

```yaml
# complete/external-secret.yaml
apiVersion: external-secrets.io/v1beta1
kind: ExternalSecret
metadata:
  name: checkout-notifier-db-sync
  namespace: checkout
spec:
  refreshInterval: 30s
  secretStoreRef:
    name: vault-backend
    kind: SecretStore
  target:
    name: checkout-notifier-db-synced
  data:
    - secretKey: password
      remoteRef:
        key: checkout/db-credentials
        property: password
```

```bash
kubectl -n checkout create serviceaccount checkout-sa
kubectl apply -f complete/secret-store.yaml
kubectl apply -f complete/external-secret.yaml
kubectl get secret checkout-notifier-db-synced -n checkout -o jsonpath='{.data.password}' | base64 -d
```

**Why `auth: kubernetes`, not a static Vault token:** exactly the "secret zero" reasoning from
`vault-dynamic-secrets` — ESO's own pod uses `checkout-sa`'s ServiceAccount token (a Kubernetes-issued
identity ESO already has, with nothing new to store) to authenticate to Vault, rather than requiring a
static Vault token to be provisioned into the cluster as yet another secret needing its own protection.

## Task 4 — proving rotation, and why silent staleness is worse

After `vault kv put ... password=v2-rotated-password` and waiting past `refreshInterval`, ESO's
controller loop notices the underlying Vault value changed and updates `checkout-notifier-db-synced`
automatically — no `kubectl` command, no deploy, no human action of any kind.

The Task 2 manually-created secret stays exactly as it was created: `checkout_app_static_password`,
now silently wrong.

**Why "silently stale" is a worse failure mode than "obviously missing":** a missing secret fails loudly
and immediately — the application can't start, or a specific request errors out, and someone investigates
right away. A **stale-but-present** secret fails **silently and gradually**: the application keeps
running, keeps *appearing* healthy, right up until the moment the real backing credential is actually
needed against a system that's already moved on (e.g., a database whose password was genuinely rotated
for a real security reason, now being connected to with the old, dead password) — at which point the
failure looks like a mysterious, hard-to-diagnose outage rather than an obvious, immediately-attributable
configuration error. This is precisely the multi-pipeline drift scenario the tutorial's Secrets Across
Multi-Pipeline material warns about, applied here to a single cluster instead of multiple CI platforms:
**a reference to a single source of truth can't go stale; a copy always eventually can.**

## Task 5 — ESO-synced Secret vs. direct `hvac` fetch

| | ESO-synced K8s Secret (this demo) | App fetches directly via `hvac` (`vault-dynamic-secrets`) |
|---|---|---|
| Application code | Zero Vault-awareness — reads a normal env var/Secret, like any other Kubernetes app | Must import a Vault client library and handle the fetch/renewal itself |
| Credential type | Whatever the source is — here, a **static** KV value | Naturally fits Vault's **dynamic** secrets — a fresh, unique, auto-expiring credential per instance |
| Rotation mechanism | ESO's own refresh loop, on a fixed interval — genuinely fast, but not instant, and not lease-based | Vault's own lease/TTL mechanism — the credential is *designed* to expire, not just periodically re-checked |
| Language/framework portability | Works identically for ANY app, any language — the app never touches Vault at all | Requires a Vault client library in whatever language the app is written in |
| Best fit | Static-ish config values, or bridging Vault into workloads/tools that can only consume plain Kubernetes Secrets (Helm charts, third-party operators expecting a Secret reference) | An application that specifically benefits from unique-per-instance, short-lived, auto-revoked credentials — most valuable for direct database/API access |

**A defensible senior-level answer:** ESO is the better default when a secret's value doesn't need to be
dynamically unique per instance and the goal is simply keeping a Kubernetes-native secret in sync with a
single source of truth, with zero application code changes — it's especially valuable for third-party
Helm charts and operators that only know how to consume a plain Kubernetes Secret and have no concept of
Vault at all. Direct application integration via `hvac` (or an equivalent client) earns its extra
complexity specifically when dynamic, per-instance, auto-expiring credentials are the actual goal — a
benefit ESO's periodic-refresh model, syncing a static KV value, doesn't provide on its own. **The two
aren't mutually exclusive in a real organization** — a platform team might use ESO broadly for
"bridge Vault into things that can't talk to Vault directly" while reserving direct dynamic-secrets
integration for the specific, highest-value services (like a database-facing service) where the extra
integration work is clearly worth it.

## See also

The tutorial's own [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
chapter's "Secrets Across Multi-Pipeline and Multi-Cloud Architectures" section covers the
single-source-of-truth principle this demo applies to Kubernetes specifically.
