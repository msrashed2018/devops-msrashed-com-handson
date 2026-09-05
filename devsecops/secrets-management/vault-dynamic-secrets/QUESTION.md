# Exercise — HashiCorp Vault: Dynamic Secrets

**Covers:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)
— Vault's core architecture, and dynamic secrets specifically, its single most differentiating feature.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step. This continues
directly from the [`secret-scanning/pre-commit-secret-scanning`](../../secret-scanning/pre-commit-secret-scanning/)
demo — `checkout-notifier` is back, this time with the database-credential problem its `config.py`
comment pointed at.

## The scenario

`start/app.py` reads order data from Postgres using one **static, shared** database user/password,
hardcoded in the app and identical across every instance that's ever run. `start/create-static-user.sql`
creates that user. Your job: stand up Vault, prove the static-credential problem, then replace it with
Vault's **dynamic secrets** — unique, automatically-expiring, per-instance database credentials.

## Task 1 — stand up Vault and Postgres, and use the basics

```bash
docker compose -f init/docker-compose.yml up -d
sleep 5
export VAULT_ADDR=http://localhost:8200
export VAULT_TOKEN=root

docker exec -i $(docker compose -f init/docker-compose.yml ps -q postgres) \
  psql -U vault_admin -d checkout < init/schema.sql
```

```bash
vault kv put secret/checkout/example-secret hello=world
vault kv get secret/checkout/example-secret
```

Confirm you can write and read a plain static secret through Vault — this is the KV engine, the
simplest possible use of Vault, before dynamic secrets enter the picture at all.

## Task 2 — prove the static-credential problem

```bash
docker exec -i $(docker compose -f init/docker-compose.yml ps -q postgres) \
  psql -U vault_admin -d checkout < start/create-static-user.sql

python3 -m venv .venv && source .venv/bin/activate
pip install -r init/requirements.txt
python start/app.py &
curl localhost:8080/orders/1
```

Confirm it works. Now think through (write it down): if `checkout_app`'s password leaked today, how
would you even know **which** running instance of this app leaked it, out of however many are deployed?
How long does that credential stay valid without someone manually noticing and rotating it?

## Task 3 — configure Vault's database secrets engine

```bash
vault secrets enable database

vault write database/config/checkout-postgres \
  plugin_name=postgresql-database-plugin \
  connection_url="postgresql://{{username}}:{{password}}@localhost:5432/checkout?sslmode=disable" \
  allowed_roles="checkout-readonly" \
  username="vault_admin" \
  password="vault_admin_dev_password"

vault write database/roles/checkout-readonly \
  db_name=checkout-postgres \
  creation_statements="CREATE ROLE \"{{name}}\" WITH LOGIN PASSWORD '{{password}}' VALID UNTIL '{{expiration}}'; GRANT SELECT ON orders TO \"{{name}}\";" \
  default_ttl="2m" \
  max_ttl="10m"
```

## Task 4 — request dynamic credentials, twice, and prove they're real and unique

```bash
vault read database/creds/checkout-readonly
vault read database/creds/checkout-readonly
```

Confirm the two calls return **different** usernames and passwords. For each one, connect directly and
prove it's a real, working Postgres login:

```bash
PGPASSWORD=<password-from-first-call> psql -h localhost -U <username-from-first-call> -d checkout -c "SELECT * FROM orders;"
```

Then wait past the `default_ttl` (2 minutes) and try the **same** command again with the same
credentials — confirm the login now **fails**, because Vault automatically revoked that specific
database user when its lease expired.

## Task 5 — build `complete/`: the app fetches dynamic credentials itself

Rewrite `complete/app.py` to fetch its database credentials from Vault at startup (using the `hvac`
Python client against `database/creds/checkout-readonly`) instead of using any hardcoded value at all —
no static `DB_CONFIG` dictionary anywhere in the file.

```bash
python complete/app.py &
curl localhost:8080/orders/1
```

Confirm it works, and confirm (via `vault list sys/leases/lookup/database/creds/checkout-readonly`, or
just re-reading `vault read database/creds/checkout-readonly` history) that a fresh, unique credential
was actually issued for this run.

## Acceptance criteria — you're done when:

- [ ] You can read/write a static KV secret through Vault.
- [ ] `start/app.py` works against the static `checkout_app` user, and you've written down the
  blast-radius answer from Task 2.
- [ ] Two calls to `vault read database/creds/checkout-readonly` return two different credentials, each
  independently verified to work against Postgres.
- [ ] The same credential fails to authenticate after its TTL expires.
- [ ] `complete/app.py` fetches its DB credential from Vault at startup — zero hardcoded credentials
  anywhere in the file.
