# Exercise — SonarQube Quality Gates

**Covers:** [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)
— SonarQube as a self-hosted SAST/code-quality platform, and Quality Gates as a concrete "security as
code" enforcement mechanism.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

`start/pricing_engine.py` is a small pricing module with four real problems SonarQube's default Quality
Gate ("Sonar Way") is specifically designed to catch: a **security hotspot** (`eval()` on a
config-driven string), a function with **excessive cyclomatic complexity**, **duplicated logic** across
two functions, and **zero test coverage**. Your job is to stand up SonarQube, see it flag all four,
enforce a real custom Quality Gate policy via the API (not just click-ops in the UI), then fix the code
until it passes.

## Task 1 — stand up SonarQube and run a baseline scan

```bash
docker compose -f init/docker-compose.yml up -d
# wait for it — this takes a minute or two the first time
curl -s -u admin:admin http://localhost:9000/api/system/status
# poll until it reports {"status":"UP"}
```

Log in at `http://localhost:9000` (default `admin`/`admin` — you'll be forced to change the password on
first login). Generate a user token: **My Account → Security → Generate Token**.

Install the scanner CLI (`sonar-scanner`), then run it against `start/`:

```bash
export SONAR_TOKEN=<your-generated-token>
sonar-scanner \
  -Dsonar.projectKey=pricing-engine \
  -Dsonar.sources=start \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=$SONAR_TOKEN
```

In the UI, find and confirm all four issues: the `eval()` security hotspot, `classify_order_tier`'s
complexity warning, the duplication between `classify_order_tier` and `summarize_us_order`, and 0%
coverage.

## Task 2 — define a real Quality Gate via the API, not the UI

A mature team doesn't hand-click Quality Gate conditions in a web UI every time they set up a new
SonarQube instance — they define it as code, via the Web API, so it's reproducible and version-controlled.
Using `curl` against SonarQube's Web API, create a **new Quality Gate** named `enterprise-strict` with
these conditions on **new code**:

- Zero new blocker or critical issues.
- Zero new security hotspots left un-reviewed.
- Line coverage on new code ≥ 80%.
- Duplicated lines on new code < 3%.

Then assign it as the Quality Gate for the `pricing-engine` project (or set it as the org default).
Look up the exact API endpoints yourself (`api/qualitygates/create`, `api/qualitygates/create_condition`,
`api/qualitygates/select`) in SonarQube's own API documentation (`http://localhost:9000/web_api`).

## Task 3 — build `complete/`: fix all four issues

1. Replace `eval()` with a safe alternative — the discount rule format doesn't need arbitrary Python
   execution, just arithmetic on one variable.
2. Refactor `classify_order_tier` to reduce cyclomatic complexity (a lookup table, early returns, or
   splitting into smaller functions are all valid — pick one and justify it).
3. Remove the duplication — `summarize_us_order` should call the (now-simplified) tier logic instead of
   reimplementing a slice of it.
4. Write real unit tests (`pytest` + `pytest-cov`) covering the new code at ≥ 80% line coverage, generate
   a coverage report SonarQube can read (`coverage.xml`), and re-scan.

```bash
pip install pytest pytest-cov
pytest --cov=complete --cov-report=xml complete/tests/

sonar-scanner \
  -Dsonar.projectKey=pricing-engine \
  -Dsonar.sources=complete \
  -Dsonar.python.coverage.reportPaths=coverage.xml \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=$SONAR_TOKEN \
  -Dsonar.qualitygate.wait=true
```

Confirm the scanner command itself now **exits 0** — `-Dsonar.qualitygate.wait=true` makes the scanner
block and fail if the Quality Gate doesn't pass, which is exactly the mechanism a CI job relies on to
gate a merge.

## Task 4 — wire it into GitHub Actions

Write `complete/.github/workflows/sonarqube.yml` using `sonarsource/sonarqube-scan-action` and
`-Dsonar.qualitygate.wait=true` (or the separate `sonarsource/sonarqube-quality-gate-action`) so a PR is
blocked if the gate fails. **Think through and write down**: a GitHub-hosted runner needs network
access to your SonarQube server's URL — for this local exercise that's `localhost`, which a
GitHub-hosted runner cannot reach at all. What would a real organization actually do here? (There are
two genuinely different, valid answers — name both.)

## Acceptance criteria — you're done when:

- [ ] The baseline scan against `start/` shows all four issue types in the SonarQube UI.
- [ ] A custom `enterprise-strict` Quality Gate exists, created via API calls you can show, with the
  four conditions above.
- [ ] `complete/pricing_engine.py` contains no `eval()`/`exec()` call.
- [ ] The scan against `complete/` with `-Dsonar.qualitygate.wait=true` exits 0.
- [ ] You can name both valid real-world answers to the CI-reachability question in Task 4.
