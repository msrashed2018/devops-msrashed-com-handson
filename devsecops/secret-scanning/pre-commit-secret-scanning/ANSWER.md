# Answer / Walkthrough — Pre-Commit & CI Secret Scanning

Reference solution for `QUESTION.md`. Read this after attempting each task yourself, not before.

## Task 1 — installing and running the scanners

```bash
gitleaks detect --source start/ --no-git --verbose
```

`--no-git` tells gitleaks to scan the working directory as plain files rather than walking git history
(there's no `.git` yet at this point). Expect a finding on `config.py`, flagged as an AWS credential —
gitleaks ships a built-in rule matching the `AKIA[0-9A-Z]{16}` pattern, AWS's own fixed key-ID prefix
format.

```bash
trufflehog filesystem start/
```

Expect trufflehog to also flag `config.py`, but by default it reports **both verified and unverified**
findings, each labeled.

**The verification question:** `trufflehog filesystem start/ --only-verified` should report **nothing**
for this file. `AKIAIOSFODNN7EXAMPLE` is AWS's own published example key — it was never a real,
activatable credential, so when trufflehog actually attempts to use it against AWS's API (that's the
whole point of "verification"), the API call fails, and `--only-verified` suppresses it. A plain
pattern-matcher (gitleaks, or trufflehog without `--only-verified`) flags anything *shaped* like a key,
including test fixtures and docs; trufflehog's verification step is what separates "this looks like a
key" from "this is an actually live, exploitable credential" — directly cutting the
false-positive/alert-fatigue problem that makes teams start ignoring scanner output altogether.

## Task 2 — proving history retains a "removed" secret

```bash
mkdir -p /tmp/checkout-notifier-practice && cp -r start/* /tmp/checkout-notifier-practice/
cd /tmp/checkout-notifier-practice
git init -b main
git add .
git commit -m "initial commit"
FIRST_COMMIT=$(git rev-parse HEAD)

git rm config.py
git commit -m "remove secrets"

git log --all --full-history -- config.py
git show "$FIRST_COMMIT":config.py
```

The final `git show` prints the full original `config.py`, `AWS_SECRET_ACCESS_KEY` and all — because
`git rm` + commit only removes the file from the **new** commit's tree; every prior commit (including
`$FIRST_COMMIT`) is untouched and still fully readable by anyone with clone access. This is the core
lesson: **the only real fix for a leaked secret is rotation, not deletion.** If you'd cloned this repo
before the "fix," you'd have the secret forever, regardless of what HEAD looks like today.

## Task 3 — building `complete/`

### 1. `config.py` — env vars, not hardcoded values

```python
"""checkout-notifier configuration.

In a real deployment these values are never hardcoded and never sit in a
plain .env file on disk either — they're fetched at runtime from a secrets
manager (HashiCorp Vault's dynamic secrets, or AWS Secrets Manager), per
DevSecOps Part 4. This module just reads whatever the runtime environment
already provides; wiring that fetch step in is the next demo in this series.
"""

import os

AWS_ACCESS_KEY_ID = os.environ["AWS_ACCESS_KEY_ID"]
AWS_SECRET_ACCESS_KEY = os.environ["AWS_SECRET_ACCESS_KEY"]
AWS_REGION = os.environ.get("AWS_REGION", "us-east-1")
ORDER_EVENTS_BUCKET = os.environ["ORDER_EVENTS_BUCKET"]

STRIPE_WEBHOOK_SIGNING_SECRET = os.environ["STRIPE_WEBHOOK_SIGNING_SECRET"]
```

Using `os.environ[...]` (not `.get(..., default)`) for the actually-sensitive values is deliberate: the
app should fail loudly at startup if a required secret isn't injected, rather than silently running with
`None` or a placeholder.

### 2. `.pre-commit-config.yaml`

```yaml
repos:
  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.18.0
    hooks:
      - id: gitleaks
```

### 3. Proving the hook blocks a commit

```bash
mkdir -p /tmp/checkout-notifier-complete && cp -r complete/* /tmp/checkout-notifier-complete/
cd /tmp/checkout-notifier-complete
git init -b main
pip install pre-commit
pre-commit install
git add .
git commit -m "initial commit"     # should succeed — no secrets present

echo 'LEAKED_KEY = "AKIAIOSFODNN7EXAMPLE"' > oops.py
git add oops.py
git commit -m "oops"
```

Expect the last commit to be **rejected**, with gitleaks' own hook output printed to the terminal
showing the finding in `oops.py` — the commit is never created. That terminal output is your proof for
the acceptance checklist. Clean up with `rm oops.py` and unstage it.

### 4. CI workflow — `.github/workflows/secret-scan.yml`

```yaml
name: Secret Scan
on: [push, pull_request]

jobs:
  gitleaks:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0   # gitleaks needs full history, not a shallow clone
      - name: Run gitleaks
        uses: gitleaks/gitleaks-action@v2
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

`fetch-depth: 0` matters specifically here: `actions/checkout`'s default is a shallow clone (depth 1),
which would let gitleaks scan only the latest commit — missing exactly the "it's still in an old commit"
scenario from Task 2. This is a real, easy-to-miss gotcha, not a defensive-programming nicety.

**Why both a local hook AND this CI job, not just one:** the local pre-commit hook catches a leak in
seconds, before it ever leaves the developer's machine — but it only runs if the hook is actually
installed, and it can be bypassed entirely with `git commit --no-verify`. The CI job is the backstop
that catches anything that slipped past the local hook, running on infrastructure the developer doesn't
control. Neither one alone is defense in depth; together they are.

## Task 4 — incident-response reasoning

The correct order:

1. **Rotate the credential immediately** — treat it as compromised the moment you know it was pushed,
   full stop. Do not spend time first trying to determine whether it was actually misused.
2. **Explicitly revoke/invalidate the old credential** — for some credential types, issuing a new one
   doesn't automatically kill the old one; confirm the old value is dead, not just superseded.
3. **Check access logs for the exposure window** — now that the credential is safely dead either way,
   investigate whether it was actually used by anyone else during the time it was live.
4. **Treat the git history itself as permanently compromised** if the repo was ever public or cloned
   outside your control — purging history (`git filter-repo`/BFG) is a secondary cleanup step, not the
   fix; it does nothing for clones that already exist.
5. **Blameless postmortem**: the real question is why the automated scanning (this exact demo) didn't
   catch it before it was ever pushed — a systemic gap to close, not an individual's fault.

**Why this order, specifically rotate-before-investigate:** every minute a real credential stays valid
is a minute an attacker — who may have found it completely independently of your own discovery, e.g. via
an automated GitHub-scraping bot, which are real and constantly running — can use it. Investigating first
trades a small amount of certainty ("was this actually exploited?") for a real, ongoing window of risk
that costs nothing to close immediately. Rotation is cheap, fast, and reversible in impact; delay is not.

## Tying back to the tutorial

This entire exercise is a hands-on walkthrough of
[Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
— secret scanning, the "sins" of secret management, and the leaked-secret incident-response sequence.
The next demo in this series (`secrets-management/vault-dynamic-secrets`) picks up exactly where this
one's `config.py` comment left off: how those environment variables actually get populated at runtime
without ever being stored anywhere static.

**See also:** [gitleaks cheat sheet](https://craftops.msrashed.com/cheatsheets/gitleaks),
[trufflehog cheat sheet](https://craftops.msrashed.com/cheatsheets/trufflehog) — full flag references for
both tools, beyond what this exercise exercises directly.
