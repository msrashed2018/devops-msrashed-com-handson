# Exercise — DAST with OWASP ZAP

**Covers:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)
— dynamic application security testing, and the hard operational line between a safe passive scan and a
genuinely dangerous active one.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

The target is [OWASP Juice Shop](https://owasp.org/www-project-juice-shop/) — an intentionally,
extensively vulnerable web application built specifically for practicing tools like this one. This
exercise has two parts: first, use ZAP against a real, running, vulnerable app and see what it actually
finds; second, fix a genuinely dangerous CI mistake sitting in `start/.github/workflows/dast.yml`.

## Task 1 — stand up the target and run a baseline (passive) scan

```bash
docker compose -f init/docker-compose.yml up -d
# wait ~30s for it to boot, then confirm:
curl -s http://localhost:3000 | head -c 200
```

```bash
docker run -t --network host zaproxy/zap-stable zap-baseline.py \
  -t http://localhost:3000 \
  -r zap-baseline-report.html
```

A baseline scan is **passive** — it crawls the app and inspects responses, but never actively attacks
it (no injected payloads, no form submissions). Open the generated report and read the actual findings:
expect things like missing security headers (`Content-Security-Policy`, `X-Frame-Options`), and
information disclosure via verbose server responses. These are real, genuine findings against a real
running app — not simulated.

## Task 2 — run a full active scan, and understand exactly what changed

```bash
docker run -t --network host zaproxy/zap-stable zap-full-scan.py \
  -t http://localhost:3000 \
  -r zap-full-report.html
```

This is dramatically more thorough — ZAP now actively injects payloads (SQLi/XSS attack strings,
malformed inputs) into every form and parameter it found while crawling. Expect meaningfully more
findings than the baseline scan, including some genuine, exploitable vulnerabilities specific to Juice
Shop's design (it's built to have them). **Write down, in your own words, why running this exact same
command against a real production system — one with a real database and real user accounts — would be
a materially different (and much riskier) decision than running it here.**

## Task 3 — find and fix the dangerous CI mistake

`start/.github/workflows/dast.yml` contains a real, specific mistake matching one of the most common
DAST misconfigurations in practice — read the code comment inline, then fix it. Build
`complete/.github/workflows/dast.yml` implementing a policy where:

1. A **baseline (passive)** scan runs on every `pull_request`, against an ephemeral/PR-preview
   environment URL (not production).
2. A **full active** scan runs only on a **schedule** (e.g. nightly) against a dedicated **staging**
   environment — never production, and never triggered by an arbitrary push.
3. Both jobs upload the generated HTML report as a build artifact (`actions/upload-artifact@v4`) so a
   human can review findings without re-running the scan locally.

## Task 4 — tune out false positives with a rules file

A stock ZAP scan will flag some things a real team has already deliberately accepted, or that don't
apply to this specific app's stack — e.g. a header that's intentionally not set for a documented reason.
ZAP supports a rules file (a plain TSV) that downgrades or ignores specific rule IDs. Pick one finding
from your Task 1 baseline report that you judge to be genuinely low-value noise for this exercise,
look up its ZAP rule ID from the report, and write `complete/.zap/rules.tsv` suppressing it — with a
one-line comment explaining *why* you judged it safe to suppress, not just that you did.

## Acceptance criteria — you're done when:

- [ ] You have a real baseline scan report and a real full active scan report from Juice Shop.
- [ ] You can explain, specifically, why the same active-scan command is safe here but dangerous against
  a real production system.
- [ ] `complete/.github/workflows/dast.yml` separates baseline-on-PR from active-on-schedule-against-staging.
- [ ] `complete/.zap/rules.tsv` exists with at least one justified suppression.
