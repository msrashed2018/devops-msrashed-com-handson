# Answer / Walkthrough — DAST with OWASP ZAP

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — baseline scan findings

Expect a report with entries like:

- **CSP Header Not Set** — no `Content-Security-Policy` header, which would otherwise restrict what
  scripts/resources a page is allowed to load, a real defense-in-depth control against XSS.
- **X-Content-Type-Options Header Missing** — without it, some browsers will try to "sniff" a response's
  content type, which can be abused to execute a file as script that was meant to be served as plain
  data.
- **Server Leaks Information via "X-Powered-By" / verbose error pages** — an attacker fingerprinting the
  stack for known-version exploits doesn't need to guess.

None of these required ZAP to attack anything — they're all visible just from crawling the app and
inspecting real HTTP responses, which is exactly what makes a baseline scan safe to run against any
environment, including (cautiously) production, on every PR.

## Task 2 — active scan, and why production is different

A full active scan against Juice Shop will typically surface genuine SQL injection, reflected/stored XSS,
and broken access control findings — this app is deliberately built with dozens of intentional
vulnerabilities across the OWASP Top 10 for exactly this kind of practice.

**Why the identical command is far riskier against a real production system:** an active scan doesn't
just *detect* — it submits real forms, injects real payloads, and follows real workflows to see what
breaks. Against Juice Shop (a disposable, stateless practice target with no real users or data) that's
harmless. Against a real production system, the exact same behavior could: create real orders in a real
database, trigger real password-reset emails to real (or guessed) user addresses, submit real payment
flows against a real payment processor's sandbox-or-worse endpoint, or — if input validation is
genuinely weak somewhere — actually delete or corrupt real data. This is precisely the tutorial's
explicit warning: **active DAST scans should only ever run against a staging/test environment, never
production**, and it's not a theoretical caution — it's describing exactly what an active scan
mechanically does.

## Task 3 — the CI fix

The mistake in `start/.github/workflows/dast.yml`: it runs `zap-full-scan.py` (the **active** scanner)
directly against `PROD_URL`, on every single `push` — no environment distinction, no schedule gate, no
human review step. This is the single most common, most damaging real-world DAST misconfiguration named
in the tutorial's own "Common Mistakes" table.

```yaml
# complete/.github/workflows/dast.yml
name: DAST
on:
  pull_request:
  schedule:
    - cron: "0 2 * * *"   # nightly, 02:00 UTC

jobs:
  baseline-scan:
    if: github.event_name == 'pull_request'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run ZAP baseline scan against the PR preview environment
        run: |
          docker run -t --network host \
            -v $(pwd)/.zap:/zap/wrk/:rw \
            zaproxy/zap-stable zap-baseline.py \
            -t ${{ vars.PR_PREVIEW_URL }} \
            -c rules.tsv \
            -r zap-baseline-report.html

      - name: Upload report
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: zap-baseline-report
          path: zap-baseline-report.html

  full-active-scan:
    if: github.event_name == 'schedule'
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Run ZAP full active scan against STAGING ONLY
        run: |
          docker run -t --network host \
            -v $(pwd)/.zap:/zap/wrk/:rw \
            zaproxy/zap-stable zap-full-scan.py \
            -t ${{ vars.STAGING_URL }} \
            -c rules.tsv \
            -r zap-full-report.html

      - name: Upload report
        if: always()
        uses: actions/upload-artifact@v4
        with:
          name: zap-full-report
          path: zap-full-report.html
```

**Why baseline-on-PR and active-on-schedule-against-staging, specifically (not the other way around):**
a baseline scan is fast and safe enough to run on every PR against an ephemeral preview URL, giving
developers feedback in minutes on obviously-missing headers/misconfigurations. A full active scan is
slow (can take 20+ minutes against a real app) and genuinely mutates state, so it doesn't belong in a
tight PR feedback loop at all — a nightly schedule against a dedicated, disposable staging environment
gets the deeper coverage without either blocking every PR or ever touching production.

## Task 4 — a justified suppression

```tsv
# complete/.zap/rules.tsv
# Format: <rule id>\t<threshold>\tIGNORE|WARN|FAIL\t<url regex, optional>
#
# 10015 = "Re-examine Cache-control Directives" — Juice Shop intentionally
# serves its static asset bundle with aggressive caching for demo/performance
# purposes; this is a deliberate, reviewed choice for this practice app, not
# an oversight. Suppressing so it doesn't drown out real findings.
10015	IGNORE
```

**Why the justification comment matters more than the suppression itself:** an un-commented rules file
that silently ignores a growing list of rule IDs over time is exactly how a scanning setup quietly loses
its value — nobody remembers *why* something was suppressed, so nobody ever revisits whether it's still
a valid call. A rules file that reads like a small, reviewed decision log is what keeps a DAST pipeline's
signal-to-noise ratio genuinely high instead of just genuinely quiet.

## See also

[owasp-zap cheat sheet](https://craftops.msrashed.com/cheatsheets/owasp-zap) for the full CLI/rules-file
reference.
