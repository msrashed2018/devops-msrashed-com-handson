# Answer / Walkthrough — SonarQube Quality Gates

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — baseline scan

`docker compose up -d` starts a single-node SonarQube Community Edition instance backed by its bundled
embedded database — fine for this exercise, not how a real production instance is run (a real deployment
points it at an external PostgreSQL database so data survives a container rebuild). Give it 1-2 minutes
on first boot; polling `api/system/status` until `"UP"` is the correct way to wait, rather than a fixed
`sleep`, since first-boot time varies by machine.

After the scan, expect in the UI:

- **Security Hotspots** tab: one hotspot on the `eval()` call, category "Code Injection."
- **Issues** tab, filtered to Code Smells: a "Cognitive Complexity" issue on `classify_order_tier`.
- **Measures → Duplications**: a duplicated block spanning `classify_order_tier` and
  `summarize_us_order`.
- **Measures → Coverage**: 0.0%, since no tests exist yet.

## Task 2 — Quality Gate as code via the Web API

```bash
# 1. Create the gate
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create" \
  --data-urlencode "name=enterprise-strict"

# 2. Zero new blocker/critical issues
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create_condition" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "metric=new_blocker_violations" \
  --data-urlencode "op=GT" \
  --data-urlencode "error=0"

curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create_condition" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "metric=new_critical_violations" \
  --data-urlencode "op=GT" \
  --data-urlencode "error=0"

# 3. Zero un-reviewed new security hotspots (percent reviewed must be 100)
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create_condition" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "metric=new_security_hotspots_reviewed" \
  --data-urlencode "op=LT" \
  --data-urlencode "error=100"

# 4. Line coverage on new code >= 80%
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create_condition" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "metric=new_coverage" \
  --data-urlencode "op=LT" \
  --data-urlencode "error=80"

# 5. Duplicated lines on new code < 3%
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/create_condition" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "metric=new_duplicated_lines_density" \
  --data-urlencode "op=GT" \
  --data-urlencode "error=3"

# 6. Assign it to the project
curl -s -u "$SONAR_TOKEN": -X POST "http://localhost:9000/api/qualitygates/select" \
  --data-urlencode "gateName=enterprise-strict" \
  --data-urlencode "projectKey=pricing-engine"
```

**Why every condition is phrased as "new code," not "overall code":** this is SonarQube's own core
design principle, called the "Clean as You Code" methodology — enforcing a strict bar on the *entire*
history of a legacy codebase on day one is usually impossible (you'd never pass the gate at all, so
teams disable it out of frustration). Enforcing the bar only on **newly written or changed** code lets a
team ratchet quality upward incrementally on every single change, without needing to first fix years of
pre-existing debt. `op=GT`/`op=LT` with `error=N` reads as "fail if this metric is greater than /
less than N" — note coverage and duplication use opposite comparison directions from each other, since
one metric should be *high* and the other *low*.

## Task 3 — the fixed `complete/pricing_engine.py`

```python
"""pricing-engine: computes a discounted order total from a rule string."""

DISCOUNT_MULTIPLIERS = {
    "PROMO10": 0.90,
    "PROMO20": 0.80,
    "MEMBER15": 0.85,
}


def apply_discount_rule(base_price: float, promo_code: str) -> float:
    """Apply a known, allowlisted discount multiplier — no eval() needed."""
    multiplier = DISCOUNT_MULTIPLIERS.get(promo_code, 1.0)
    return base_price * multiplier


_TIER_TABLE = [
    # (min_items, min_value, requires_member) -> base tier name
    (10, 500, True, "platinum"),
    (10, 500, False, "gold"),
    (10, 0, True, "silver-member"),
    (10, 0, False, "silver"),
    (0, 0, True, "bronze-member"),
    (0, 0, False, "bronze"),
]


def classify_order_tier(item_count: int, total_value: float, is_member: bool, region: str, has_coupon: bool) -> str:
    """Classify an order into a pricing tier using a lookup table instead of
    nested conditionals — the same decision logic, far lower cognitive
    complexity, and a single place to add a new tier rule in the future.
    """
    base_tier = "bronze"
    for min_items, min_value, requires_member, name in _TIER_TABLE:
        if item_count > min_items and total_value >= min_value and is_member == requires_member:
            base_tier = name
            break

    if base_tier in ("platinum",) and region in ("US", "EU"):
        base_tier = f"{base_tier}-{region.lower()}"
        if has_coupon:
            base_tier += "-coupon"
    elif base_tier == "gold" and region in ("US", "EU"):
        base_tier = f"{base_tier}-{region.lower()}"
    elif base_tier == "bronze-member" and has_coupon:
        base_tier += "-coupon"

    return base_tier


def summarize_us_order(item_count: int, total_value: float, is_member: bool) -> dict:
    """No longer duplicates tier logic — delegates to classify_order_tier."""
    tier = classify_order_tier(item_count, total_value, is_member, region="US", has_coupon=False)
    return {"region": "US", "tier": tier, "item_count": item_count}
```

```python
# complete/tests/test_pricing_engine.py
from pricing_engine import apply_discount_rule, classify_order_tier, summarize_us_order


def test_apply_discount_rule_known_code():
    assert apply_discount_rule(100.0, "PROMO10") == 90.0


def test_apply_discount_rule_unknown_code_no_discount():
    assert apply_discount_rule(100.0, "NOT_REAL") == 100.0


def test_classify_order_tier_platinum_us_member_with_coupon():
    assert classify_order_tier(11, 600, True, "US", True) == "platinum-us-coupon"


def test_classify_order_tier_bronze_default():
    assert classify_order_tier(1, 10, False, "US", False) == "bronze"


def test_summarize_us_order_delegates_to_classify_order_tier():
    result = summarize_us_order(11, 600, True)
    assert result == {"region": "US", "tier": "platinum-us", "item_count": 11}
```

```bash
pytest --cov=complete --cov-report=xml complete/tests/

sonar-scanner \
  -Dsonar.projectKey=pricing-engine \
  -Dsonar.sources=complete \
  -Dsonar.python.coverage.reportPaths=coverage.xml \
  -Dsonar.host.url=http://localhost:9000 \
  -Dsonar.token=$SONAR_TOKEN \
  -Dsonar.qualitygate.wait=true
```

Expect exit code `0`, and the SonarQube UI to show `pricing-engine` passing `enterprise-strict`.

## Task 4 — CI workflow, and the reachability question

```yaml
# complete/.github/workflows/sonarqube.yml
name: SonarQube Quality Gate
on: [push, pull_request]

jobs:
  sonarqube:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0

      - name: SonarQube Scan
        uses: sonarsource/sonarqube-scan-action@v5
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
          SONAR_HOST_URL: ${{ secrets.SONAR_HOST_URL }}
        with:
          args: >
            -Dsonar.qualitygate.wait=true

      - name: Quality Gate check
        uses: sonarsource/sonarqube-quality-gate-action@v1
        timeout-minutes: 5
        env:
          SONAR_TOKEN: ${{ secrets.SONAR_TOKEN }}
```

**The reachability question, both valid real-world answers:**

1. **Self-host SonarQube somewhere GitHub-hosted runners can actually reach** — a real internet-routable
   (or VPN/self-hosted-runner-reachable) server, not `localhost`, with `SONAR_HOST_URL` stored as a repo
   or org secret. This is the common choice for an organization already running its own infrastructure
   and comfortable operating a stateful service (backups, upgrades, the external-database point from
   Task 1's answer).
2. **Use SonarCloud** — Sonar's own hosted SaaS product, API- and workflow-compatible with the same
   GitHub Actions used here (same scan action, same Quality Gate concept), with zero server operations at
   all. This is the common choice for a team that doesn't want to own SonarQube's operational overhead —
   directly the same "operate it yourself vs. use the managed cloud-native equivalent" tradeoff already
   covered for HashiCorp Vault vs. AWS Secrets Manager elsewhere in this course.

## See also

[sonar-scanner cheat sheet](https://craftops.msrashed.com/cheatsheets/sonar-scanner) for the full CLI
reference.
