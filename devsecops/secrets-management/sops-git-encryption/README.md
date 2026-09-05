# Encrypting Secrets in Git with SOPS + age

**What you'll learn:** why a base64-encoded Kubernetes Secret committed to git is trivially readable,
encrypting it with Mozilla SOPS + age so it's genuinely safe to commit (keys stay readable for reviewable
diffs, values become ciphertext), decrypting at apply time, and an honest "did this actually fix
anything" comparison against Vault's dynamic secrets.

**Prerequisites:** [`sops`](https://github.com/getsops/sops#installation), [`age`](https://github.com/FiloSottile/age#installation), `kubectl` (a `kind` cluster to apply against).

**Related tutorial:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
and [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
(the base64-is-not-encryption point this demo extends) — see also
[`secrets-management/vault-dynamic-secrets`](../vault-dynamic-secrets/) for the comparison this demo's
Task 5 asks you to make.

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no keys generated yet
start/        — the naive "before" state: a plaintext (base64-only) Kubernetes Secret manifest,
                committed to git — the same static-credential sin as vault-dynamic-secrets, this time
                sitting directly in a GitOps repo
QUESTION.md   — the exercise: prove the base64 problem, encrypt with SOPS+age, decrypt and apply, wire
                into CI, then compare against Vault
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through `age-keygen`, `.sops.yaml`, encrypting/decrypting, and
building `complete/` step by step.

## Clean up

```bash
rm -f age-key.txt
kubectl delete secret checkout-notifier-db -n checkout --ignore-not-found
```
