# Exercise — Encrypting Secrets in Git with SOPS + age

**Covers:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)'s
secret-scanning and secrets-manager material, and directly extends
[Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)'s
point that "Kubernetes Secrets are only base64-encoded, not encrypted, by default." This demo covers a
genuinely common pattern the tutorial doesn't: encrypting secrets **so they're actually safe to commit to
a GitOps repository**, rather than fetching them at runtime from Vault (the `vault-dynamic-secrets` demo).

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — prove the base64 problem, concretely

```bash
cat start/secrets.yaml
echo "Y2hlY2tvdXRfYXBwX3N0YXRpY19wYXNzd29yZA==" | base64 -d
```

Confirm the real password is trivially recoverable — this is the exact scenario the "before" state of
the `vault-dynamic-secrets` demo warned about, except this time the credential isn't hardcoded in
application source, it's sitting in a **git-committed Kubernetes manifest**, which is arguably worse:
anyone who ever clones this repository has it, forever, the same "removed from HEAD ≠ removed from
history" lesson from the `secret-scanning` demo applies here too.

## Task 2 — set up SOPS with age

```bash
age-keygen -o age-key.txt
# Note the public key it prints (starts with age1...)
```

Write `complete/.sops.yaml`:

```yaml
creation_rules:
  - path_regex: secrets/.*\.yaml$
    age: <the age1... public key from age-keygen>
```

Copy `start/secrets.yaml` into `complete/secrets/secrets.yaml`, then encrypt it in place:

```bash
export SOPS_AGE_KEY_FILE=./age-key.txt
sops -e -i complete/secrets/secrets.yaml
```

Open the file. Confirm the **keys** (`DB_PASSWORD`, `apiVersion`, `kind`, ...) are still fully readable —
SOPS only encrypts values — while the actual secret value is now ciphertext. Write down why keeping keys
readable (rather than encrypting the whole file as one opaque blob) is a genuinely useful property for a
file that lives in git.

## Task 3 — decrypt and apply

```bash
sops -d complete/secrets/secrets.yaml | kubectl apply -f -
```

Confirm this actually creates the real, decrypted Secret in a cluster (a `kind` cluster is fine) — the
encrypted file in git is never itself a valid Kubernetes manifest; it must be decrypted first, at the
moment it's actually used.

## Task 4 — wire it into CI, and confront the "secret zero" problem

Write `complete/.github/workflows/deploy.yml` decrypting this secret during a deploy job using an age
private key stored as a GitHub Actions secret (`SOPS_AGE_KEY`).

**Now answer this directly, in writing:** the age private key itself has to be stored *somewhere* to make
this automation work — as a GitHub Actions secret in this case. Is this actually a **materially different**
security posture than the "before" state in Task 1 (a plaintext secret directly in git), or have you just
moved the problem one level up? Be specific about what's actually different (hint: think about *blast
radius* and *what specifically leaking a copy of this repo vs. leaking this one CI secret each expose) —
this is the exact "secret zero" reasoning from the Secrets Management & IAM material, applied to a new
mechanism.

## Task 5 — SOPS vs. Vault: a real comparison

Having now built both this demo and `vault-dynamic-secrets`, write your own comparison: for a small team
running a GitOps-based deployment pipeline with no dedicated platform/security engineering headcount, is
SOPS+age or Vault the better starting point? What changes your answer as the organization grows?

## Acceptance criteria — you're done when:

- [ ] You've decoded the base64 "secret" yourself and confirmed it's trivially recoverable.
- [ ] `complete/secrets/secrets.yaml` has readable keys and encrypted values after `sops -e`.
- [ ] `sops -d ... | kubectl apply -f -` actually creates a working Secret in a real cluster.
- [ ] `complete/.github/workflows/deploy.yml` exists and decrypts using a CI-stored age key.
- [ ] You have a specific, honest written answer to Task 4's "did you actually fix anything" question.
- [ ] You have a specific written answer to Task 5's SOPS-vs-Vault tradeoff.
