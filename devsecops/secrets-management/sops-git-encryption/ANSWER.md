# Answer / Walkthrough — Encrypting Secrets in Git with SOPS + age

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1-3 — the mechanics

`base64 -d` instantly recovers `checkout_app_static_password` — proving base64 is encoding, not
encryption, with your own hands rather than just reading the claim.

After `sops -e -i`, the file looks like:

```yaml
apiVersion: apiVersion:enc_json_start:...
data:
    DB_PASSWORD: ENC[AES256_GCM,data:Xk3f...,iv:...,tag:...,type:str]
sops:
    age:
        - recipient: age1qy...
          enc: |
            -----BEGIN AGE ENCRYPTED FILE-----
            ...
            -----END AGE ENCRYPTED FILE-----
    ...
```

(SOPS's exact encrypted-key handling varies slightly by format/version — the core, load-bearing point is
what your own actual output shows: value payloads become `ENC[...]` ciphertext blobs; structural keys stay
plaintext.) **Why keeping keys readable matters for a git-committed file specifically:** a `git diff`
against an encrypted SOPS file still shows *which key changed* even though you can't see the new value —
a reviewer can confirm "yes, `DB_PASSWORD` was rotated in this PR" without ever seeing the actual secret,
which is exactly the kind of reviewable, auditable change history a fully-opaque encrypted blob (e.g., a
GPG-encrypted tarball of the whole file) would destroy entirely.

`sops -d complete/secrets/secrets.yaml | kubectl apply -f -` decrypts to plain YAML in memory and pipes
it straight to `kubectl` — the plaintext secret value only ever exists transiently in that pipe, never
written back to disk as a decrypted file (a real, deliberate operational discipline — never leave a `sops
-d` output sitting in a file that could itself get accidentally committed).

## Task 4 — did this actually fix anything?

**Yes, materially — but it's worth being precise about exactly what changed, not just asserting "it's
better."** The age private key is still a secret that has to be stored somewhere (a GitHub Actions
secret), so in the narrowest sense, you're right that the "secret zero" problem hasn't been eliminated —
this is the exact same structural point the tutorial's Secret Zero section makes about every mechanism
in this space. But the **blast radius is genuinely, concretely different**:

- **Before (Task 1):** anyone who ever clones this git repository — every current team member, every
  future team member, anyone the repo was ever shared with, forever, per the "still in git history"
  lesson — has the actual database password, immediately, with zero additional steps.
- **After (Task 2-4):** anyone who clones the repository has an encrypted blob that's cryptographically
  useless without the age private key. That key lives in exactly **one** place (GitHub's own encrypted
  secrets store), is never itself committed to git, and — critically — **can be rotated independently of
  the git history it protects**: rotating the age key and re-encrypting doesn't require rewriting any
  git history at all, unlike a secret that leaked directly into a commit.

**The honest framing:** SOPS doesn't eliminate the need to protect a credential somewhere — it
concentrates that protection into exactly one, purpose-built, access-controlled location (a secrets-store
mechanism designed for exactly this) instead of leaving the actual data spread across every clone of a
git repository that was never designed to be a secrets store at all. That's a real, meaningful reduction
in exposure, even though it doesn't make the word "secret zero" disappear from the conversation entirely.

## Task 5 — SOPS vs. Vault, a real tradeoff

**For a small team with no dedicated platform/security engineering headcount, SOPS+age is very often the
better starting point:** it requires **zero infrastructure to operate** — no server to run, patch, back
up, or keep available; secrets live and version alongside the exact GitOps manifests that consume them,
using tooling (`git`, a CLI) the team already uses daily; and the entire mental model (a file, encrypted,
committed, decrypted at apply time) is small enough for one person to fully understand and operate
correctly.

**What changes the answer as the organization grows:** Vault's advantages compound specifically with
scale and complexity that SOPS structurally can't address:

- **Dynamic secrets** (the `vault-dynamic-secrets` demo's core lesson) — SOPS-encrypted values are still
  **static**; nothing about SOPS itself makes a credential automatically expire or become unique per
  instance. A growing number of services sharing one long-lived database password is exactly the problem
  dynamic secrets solve, and SOPS has no answer to it at all.
- **Centralized, real-time audit** — Vault logs every single secret access, centrally, in real time.
  SOPS's "audit trail" is git's own commit history, which tells you *when a value changed*, not *who
  actually read/decrypted it and when* — a materially weaker audit posture once "who accessed this
  credential and when" becomes a real compliance/incident-response requirement (directly the tutorial's
  Audit Evidence material).
- **Revocation without a rewrite** — revoking a Vault-issued credential is one API call; "revoking" a
  SOPS-committed secret means rotating the underlying credential (e.g., changing the actual database
  password) and re-encrypting, since the encrypted blob itself, once decrypted by anyone with the key at
  any point, can't be un-seen.

**A defensible senior-level answer:** start with SOPS+age for a small team's GitOps secrets — it's
genuinely appropriate, not just "good enough for now" — and treat the specific triggers for migrating to
(or layering in) Vault as: needing dynamic/auto-expiring credentials, needing centralized real-time audit
of secret access specifically, or the operational overhead of running Vault becoming justified by the
number of services/teams now depending on consistent secret governance.

## See also

The tutorial's own [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
chapter's "Secret Zero Problem" and "Dedicated Secrets Managers" sections cover this exact tradeoff space
in more depth.
