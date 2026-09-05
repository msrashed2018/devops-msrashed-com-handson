# Answer / Walkthrough — HashiCorp Vault: Dynamic Secrets

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 2 — the blast-radius answer

With one shared static credential, **there is no way to tell which running instance leaked it** — every
instance's database activity is authenticated as the exact same `checkout_app` user, so Postgres's own
logs can't distinguish "instance A did this query" from "instance B did this query." And the credential
stays valid **indefinitely** — until a human notices (via a scan, an audit, or worse, an actual incident)
and manually rotates it, which could be days, weeks, or never. This is precisely the "static secret
model" risk diagram from the tutorial: unbounded exposure window, zero per-instance traceability.

## Task 3-4 — how the database secrets engine actually works

`vault write database/config/checkout-postgres` gives Vault its **own** admin-level credential to
Postgres (`vault_admin`) — Vault uses this one, real admin credential to create and drop the
short-lived, per-request users it hands out, so it needs privileges to `CREATE ROLE`/`DROP ROLE` itself.

`vault write database/roles/checkout-readonly` defines the **template** for every credential Vault will
generate on request: `creation_statements` is literal SQL, with `{{name}}`, `{{password}}`, and
`{{expiration}}` substituted by Vault at generation time. `default_ttl=2m` means each generated user is
automatically revoked (Vault runs the equivalent of `DROP ROLE`) 2 minutes after issuance unless
explicitly renewed; `max_ttl=10m` is the hard ceiling even with renewals.

```bash
vault read database/creds/checkout-readonly
# Key                Value
# ---                -----
# lease_id            database/creds/checkout-readonly/AbCdEf123...
# lease_duration      2m
# username            v-token-checkout-r-XXXXXXXXXXXXXXXX
# password            <randomly generated>

vault read database/creds/checkout-readonly
# a COMPLETELY DIFFERENT username/password from the call above
```

Each call to `vault read database/creds/...` actually runs `creation_statements` against Postgres right
then, creating a genuinely new database role that didn't exist a moment before. Connecting with each
one's exact username/password succeeds — these aren't Vault-internal fictions, they're real Postgres
logins. After the 2-minute TTL, Vault's own internal lease-expiration process runs the equivalent of
`DROP ROLE "<that specific username>"` — the same credential that worked a moment ago now fails to
authenticate at all, because the database user it named **no longer exists**.

**This is the core mechanism behind the tutorial's "killer feature" framing:** a leaked dynamic
credential has a bounded, automatic expiration built in from the moment it's issued — nobody has to
notice a leak and manually rotate anything, because the credential was never going to be valid past its
TTL regardless of whether it leaked. And because each instance gets its own uniquely-named user, Postgres's
own logs now genuinely distinguish which credential (and therefore which specific application instance)
performed a given action — directly answering Task 2's blast-radius question.

## Task 5 — the app fetching its own dynamic credential

```python
"""checkout-notifier: reads order status from Postgres.

Fetches a fresh, unique, short-lived database credential from Vault at
startup instead of using any static value — see QUESTION.md.
"""

import hvac
import psycopg2
from flask import Flask, jsonify

app = Flask(__name__)

vault_client = hvac.Client(url="http://localhost:8200", token="root")
db_creds = vault_client.secrets.database.generate_credentials(name="checkout-readonly")

DB_CONFIG = {
    "host": "localhost",
    "port": 5432,
    "dbname": "checkout",
    "user": db_creds["data"]["username"],
    "password": db_creds["data"]["password"],
}


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/<order_id>")
def get_order(order_id: str):
    conn = psycopg2.connect(**DB_CONFIG)
    cur = conn.cursor()
    cur.execute("SELECT id, customer_email, status FROM orders WHERE id = %s", (order_id,))
    row = cur.fetchone()
    conn.close()
    if not row:
        return {"error": "not found"}, 404
    return jsonify({"id": row[0], "customer_email": row[1], "status": row[2]})


if __name__ == "__main__":
    app.run(port=8080)
```

**What's still missing for a genuinely production-ready version, worth naming even though this exercise
doesn't require building it:** this app fetches its credential once, at startup — it will start failing
once the lease expires unless something renews it. A real deployment uses the **Vault Agent** (a sidecar
process that automatically renews leases and can write a fresh credential to a file the app reloads) or a
library that handles renewal internally, rather than a one-shot fetch. It also authenticates to Vault
using a static root token here (`token="root"`), which is fine for this local dev-mode exercise but is
itself exactly the "secret zero" problem the tutorial names — a real deployment on Kubernetes would use
Vault's **Kubernetes auth method** instead (the pod's own ServiceAccount token proves its identity to
Vault, with no static Vault token stored anywhere) — see the tutorial's Vault section for the exact
`vault write auth/kubernetes/role/...` configuration, and try wiring it up yourself against the cluster
from the [`kubernetes-security/cluster-hardening`](../../kubernetes-security/cluster-hardening/) demo as
an optional extension if you want to go further.

## See also

The tutorial's own [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
chapter covers Vault's Kubernetes auth method and the "secret zero" problem in full depth.
