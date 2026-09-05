# Exercise — Pre-Commit & CI Secret Scanning

**Covers:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
— secret scanning, and what to do the moment a secret leaks.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step — use it to check
your work or when you're genuinely stuck, not as a first move.

## The scenario

`start/` is `checkout-notifier`, a tiny Flask app. It works, but whoever wrote `config.py` hardcoded a
set of credentials directly into a file that's about to be committed to git — exactly the "sin" from
Part 4's "Sins of Secret Management" list, and exactly the scenario from Part 1's Worked Practice
Problem 3 ("an engineer pushes a commit containing a hardcoded AWS access key").

`start/config.py` hardcodes both credentials directly in source — exactly the pattern
[Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)'s
"Sins of Secret Management" section warns about. Both values are safe, publicly-documented placeholders
(AWS's own official example key; a synthetic Stripe-shaped string) — but for this exercise, treat them
as if they were real. The whole point is that a scanner (and a reviewer) can't tell the difference just
by looking at the string shape, and neither should you while practicing the workflow.

## Task 1 — install the tools, and prove they actually find something

Install both scanners locally:

```bash
# gitleaks — check https://github.com/gitleaks/gitleaks/releases for your platform,
# or via a package manager if available (brew install gitleaks, etc.)

# trufflehog — https://github.com/trufflesecurity/trufflehog#install
```

Run each directly against the `start/` folder (before it's even in git) and confirm both report a
finding for `config.py`:

```bash
gitleaks detect --source start/ --no-git --verbose
trufflehog filesystem start/
```

**Question to answer yourself (write your answer as a comment at the top of your own notes, or just
think it through):** `trufflehog`'s whole differentiating feature is *verification* — attempting to
actually use a found credential against its real provider API to confirm it's live. Given these are
known-fake example credentials, what do you expect `trufflehog filesystem start/ --only-verified` to
report, and why? Try it and see if you were right.

## Task 2 — reproduce the "it's still in history" problem on purpose

Create a fresh local git repo from `start/`, commit the vulnerable file, then "fix" it the naive
(wrong) way, and confirm the secret is still fully recoverable from history:

```bash
mkdir -p /tmp/checkout-notifier-practice && cp -r start/* /tmp/checkout-notifier-practice/
cd /tmp/checkout-notifier-practice
git init -b main
git add .
git commit -m "initial commit"

# now "fix" it the wrong way
git rm config.py
git commit -m "remove secrets"

# prove the secret is STILL there
git log --all --full-history -- config.py
git show <the-first-commit-hash>:config.py
```

Confirm you can still see `AWS_SECRET_ACCESS_KEY` in the output of that last command. This is the core
lesson: deleting a line and committing does **not** remove a secret from a shared repo.

## Task 3 — build `complete/`: fix it for real

Starting from a clean copy of `start/`, build `complete/` in this example's own directory (not
`/tmp`) with:

1. **`config.py` reading from environment variables**, not hardcoded values — with a clear comment on
   where a real deployment would actually source them from (Vault dynamic secrets or AWS Secrets
   Manager, per Part 4 — you don't need to stand up Vault for *this* exercise, that's the next demo).
2. **A working `.pre-commit-config.yaml`** using the `gitleaks` pre-commit hook.
3. **Prove the hook actually works**: in a fresh git repo initialized from your `complete/` folder, run
   `pip install pre-commit && pre-commit install`, then deliberately try to commit a file containing a
   fake-but-real-shaped secret (e.g. reintroduce the AWS example key in a throwaway file) and confirm
   the commit is **blocked** before it's created.
4. **A CI workflow** (`.github/workflows/secret-scan.yml`, GitHub Actions) that also runs gitleaks on
   every push/PR — defense in depth per Part 1's diagram (local hook catches it first; CI catches
   anything that bypassed the local hook, e.g. a `--no-verify` commit).

## Task 4 — incident-response reasoning (no commands, just think it through)

Suppose Task 2's scenario had been real: a genuinely live AWS key sat in your git history for three
days before you noticed, in a repo other people had already cloned. Write down, in your own words, the
correct order of operations — and specifically justify *why* that order (not a different one). Check
your answer against
[Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)'s
"What to Do the Moment a Secret Leaks" section once you've written your own.

## Acceptance criteria — you're done when:

- [ ] `gitleaks detect --source start/ --no-git` reports at least one finding.
- [ ] You've seen, with your own eyes, the leaked secret still readable via `git show` after a naive
  `git rm` + commit.
- [ ] `complete/config.py` contains **zero** hardcoded credential values.
- [ ] `gitleaks detect --source complete/ --no-git` reports **zero** findings.
- [ ] A real `git commit` attempt containing a fake secret is blocked by your installed pre-commit hook,
  with the terminal output to prove it.
- [ ] `.github/workflows/secret-scan.yml` exists and would run gitleaks on `push`/`pull_request`.
- [ ] You can explain, out loud or in writing, why "rotate first, investigate second" is the right order.
