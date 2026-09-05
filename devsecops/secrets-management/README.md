# Secrets management examples

Companion code for [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`vault-dynamic-secrets`](vault-dynamic-secrets/) | HashiCorp Vault's KV and database secrets engines — unique, automatically-expiring, per-instance database credentials |
| [`sops-git-encryption`](sops-git-encryption/) | Mozilla SOPS + age — encrypting secrets so they're actually safe to commit to a GitOps repository |
| [`external-secrets-operator`](external-secrets-operator/) | Syncing Vault into a native Kubernetes Secret, with automatic rotation propagation and zero application-code Vault-awareness |

Every example is independently runnable — see its own README for exact prerequisites and commands.
