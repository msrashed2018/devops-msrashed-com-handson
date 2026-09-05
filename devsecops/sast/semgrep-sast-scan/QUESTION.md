# Exercise — SAST with Semgrep

**Covers:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)
— static analysis, custom rule authoring, and gating a pipeline on findings.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Why this matters (real incidents, not a theoretical exercise)

SQL injection isn't a textbook risk — it's caused some of the largest breaches on record:

- **TalkTalk (2015):** a UK telecom, breached via SQL injection on a public-facing web page, exposing
  personal data for roughly 157,000 customers and resulting in a regulatory fine.
- **Heartland Payment Systems (2008):** attackers used SQL injection to plant malware on the payment
  processor's network, ultimately exposing over 100 million card numbers — one of the largest breaches
  in history at the time.

Both were the exact pattern in `start/app.py`'s `/orders/search` endpoint: user input concatenated
directly into a SQL string instead of a parameterized query. A SAST tool exists specifically to catch
this **before** it ships, at the cost of a few seconds in CI — not after it's a headline.

## Task 1 — install Semgrep and confirm it finds both vulnerabilities

```bash
pip install semgrep
semgrep --config=p/security-audit start/
semgrep --config=p/owasp-top-ten start/
```

Confirm Semgrep flags **both** `/orders/search` (SQL injection, string concatenation into a query) and
`/diagnostics/ping` (OS command injection via `os.popen` with unsanitized input). Read the finding
messages carefully — note which specific line and which specific data-flow path each one names.

## Task 2 — write a custom rule

The built-in rulesets are broad; a mature team also writes rules for its own house-specific mistakes.
Write a custom Semgrep rule (YAML, using `pattern` or `pattern-regex`) that specifically flags
**string-concatenation into a SQL query call** — the exact anti-pattern in `search_orders()` — even
without relying on the generic community ruleset. Save it as `complete/semgrep-rules/sql-string-concat.yaml`
and confirm it fires against `start/app.py`:

```bash
semgrep --config complete/semgrep-rules/sql-string-concat.yaml start/
```

## Task 3 — build `complete/`: fix both vulnerabilities

Starting from a clean copy of `start/`, build `complete/` with:

1. `/orders/search` using a **parameterized query** (`cursor.execute(query, (email,))`), not string
   concatenation.
2. `/diagnostics/ping` using `subprocess.run([...], shell=False)` with an **argument list**, not a shell
   string — and validate the `host` input against a strict allowlist pattern (a hostname/IP shape) before
   it's used at all, since even a non-shell subprocess call can be abused if the argument itself isn't
   sanitized.
3. Confirm `semgrep --config=p/security-audit complete/` reports **zero** findings on these two
   endpoints.

## Task 4 — wire it into CI the way a real team would

Semgrep's own CI-purpose command (`semgrep ci`) does diff-aware scanning on pull requests — only
re-scanning changed files — and can push results into GitHub's native Code Scanning UI via SARIF.
Write `complete/.github/workflows/sast.yml` that:

1. Runs on `push` and `pull_request`.
2. Runs `semgrep scan --config=p/security-audit --config=p/owasp-top-ten --sarif --output semgrep.sarif .`
3. Uploads the SARIF file using `github/codeql-action/upload-sarif@v3` (requires the job to declare
   `permissions: security-events: write`).
4. Fails the job (non-zero exit) if any `ERROR`-severity finding exists — decide and justify: should a
   `WARNING`-severity finding also fail the build, or just get surfaced? There's a real, defensible
   tradeoff here — alert fatigue vs. missed real issues — write your reasoning down.

## Acceptance criteria — you're done when:

- [ ] `semgrep --config=p/security-audit start/` reports findings for both endpoints.
- [ ] Your custom rule in `complete/semgrep-rules/` fires on the original vulnerable code.
- [ ] `semgrep --config=p/security-audit complete/` reports zero findings for the two fixed endpoints.
- [ ] You can explain why `subprocess.run([...], shell=False)` alone isn't sufficient without also
  validating the `host` value.
- [ ] `complete/.github/workflows/sast.yml` exists, uploads SARIF to GitHub Code Scanning, and fails the
  job on error-severity findings.
