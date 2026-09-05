# Answer / Walkthrough — SAST with Semgrep

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — running the built-in rulesets

```bash
semgrep --config=p/security-audit start/
semgrep --config=p/owasp-top-ten start/
```

Both should flag `app.py` twice:

- **`search_orders()`**: a taint-analysis finding — Semgrep traces `request.args.get("email", "")` (a
  *source*, untrusted input) flowing into the string that's passed to `conn.execute(...)` (a *sink*)
  with no sanitization in between. This is data-flow analysis, not just text pattern-matching: Semgrep
  is following the variable `email` through the concatenation into the `query` variable, then into the
  `.execute()` call.
- **`diagnostics_ping()`**: the same source/sink shape, but the sink is `os.popen(...)` — a shell
  invocation — which Semgrep's rules recognize as a command-injection sink whenever untrusted input
  reaches it unsanitized.

## Task 2 — a custom rule for the house-specific anti-pattern

```yaml
# complete/semgrep-rules/sql-string-concat.yaml
rules:
  - id: sql-query-string-concatenation
    languages: [python]
    severity: ERROR
    message: >
      A SQL query string is being built with string concatenation instead of a
      parameterized query. This is the exact pattern behind real-world breaches
      like TalkTalk (2015) and Heartland (2008). Use a parameterized query:
      cursor.execute("... WHERE col = ?", (value,)) instead.
    patterns:
      - pattern-either:
          - pattern: $QUERY = "..." + $INPUT
          - pattern: $QUERY = $INPUT + "..."
      - pattern-inside: |
          def $FUNC(...):
              ...
```

```bash
semgrep --config complete/semgrep-rules/sql-string-concat.yaml start/
```

This mirrors exactly the shape of a custom rule a real security team would add after a code review
catches a new house-specific mistake pattern — broad community rulesets (`p/security-audit`) catch the
general case, but a team's own rules catch the exact anti-patterns *their* codebase keeps repeating.

## Task 3 — the fixed `complete/app.py`

```python
import re
import sqlite3
import subprocess

from flask import Flask, jsonify, request

app = Flask(__name__)
DB_PATH = "/tmp/checkout-api.db"

# Strict allowlist: letters, digits, dots, hyphens only — rejects anything
# that could be interpreted as a second shell token or argument.
HOSTNAME_PATTERN = re.compile(r"^[a-zA-Z0-9.\-]{1,253}$")


@app.get("/orders/search")
def search_orders():
    email = request.args.get("email", "")
    conn = sqlite3.connect(DB_PATH)
    rows = conn.execute(
        "SELECT id, customer_email, status FROM orders WHERE customer_email = ?",
        (email,),
    ).fetchall()
    conn.close()
    return jsonify(rows)


@app.get("/diagnostics/ping")
def diagnostics_ping():
    host = request.args.get("host", "localhost")
    if not HOSTNAME_PATTERN.match(host):
        return {"error": "invalid host"}, 400
    result = subprocess.run(
        ["ping", "-c", "1", host],
        capture_output=True,
        text=True,
        timeout=5,
    )
    return {"output": result.stdout}
```

**Why the allowlist check is required even after switching to `subprocess.run([...], shell=False)`:**
`shell=False` with an argument list stops shell metacharacters (`;`, `|`, `` ` ``, `$()`) from being
interpreted as a second command — that alone defeats the exact payload in `start/`'s docstring example.
But `ping` itself still accepts flags: a value like `-c 1 && rm -rf /` won't work without a shell to
interpret `&&`, but a crafted host value starting with `-` could still be parsed as a `ping` flag rather
than a hostname (argument injection, a distinct but related class of vulnerability). The allowlist closes
that gap by rejecting anything that isn't shaped like an actual hostname/IP before it ever reaches
`subprocess.run`. **The general principle: eliminating the shell closes one specific injection vector;
input validation is a separate, still-necessary layer — defense in depth, not an either/or.**

```bash
semgrep --config=p/security-audit complete/
# Expected: 0 findings for search_orders / diagnostics_ping
```

## Task 4 — CI workflow

```yaml
# complete/.github/workflows/sast.yml
name: SAST
on: [push, pull_request]

permissions:
  contents: read
  security-events: write

jobs:
  semgrep:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Install Semgrep
        run: pip install semgrep

      - name: Run Semgrep and generate SARIF
        run: |
          semgrep scan \
            --config=p/security-audit \
            --config=p/owasp-top-ten \
            --config=semgrep-rules/sql-string-concat.yaml \
            --sarif --output semgrep.sarif .

      - name: Upload SARIF to GitHub Code Scanning
        uses: github/codeql-action/upload-sarif@v3
        with:
          sarif_file: semgrep.sarif
        if: always()   # upload findings even if the next step fails the job

      - name: Fail the build on ERROR-severity findings
        run: semgrep scan --config=p/security-audit --config=p/owasp-top-ten --error .
```

**Why two separate Semgrep invocations (one for SARIF, one with `--error`):** the SARIF-generating run
is deliberately non-failing (`if: always()` on the upload step needs the SARIF file to exist even if
findings are severe) so the results always reach GitHub's Code Scanning dashboard for visibility; the
second, `--error`-flagged run is what actually blocks the merge. Separating "record everything" from
"gate the pipeline" is a real, deliberate pattern — it means a `WARNING`-level finding still shows up for
triage without blocking anyone's work.

**On the WARNING-vs-ERROR tradeoff (Task 4's judgment call):** the defensible answer is to gate only on
`ERROR`-severity findings and let `WARNING`-severity findings surface in the PR/Code Scanning UI without
blocking. Gating on every single finding — including low-confidence pattern matches — is exactly the
mistake that trains developers to stop reading scanner output at all (the same alert-fatigue dynamic
covered by the dependency-scanning and observability material elsewhere in this course). A mature setup
tunes thresholds over time as false-positive rates on specific rules become known, rather than gating
everything from day one.

## See also

[Semgrep cheat sheet](https://craftops.msrashed.com/cheatsheets/semgrep) for the full CLI/rule-syntax
reference.

Sources for the real-world incidents cited in `QUESTION.md`: this is well-documented, widely reported
security history — search "TalkTalk 2015 SQL injection breach" and "Heartland Payment Systems 2008
breach" for primary coverage if you want the full case-study detail.
