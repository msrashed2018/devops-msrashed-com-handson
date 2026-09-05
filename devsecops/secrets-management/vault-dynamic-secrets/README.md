# HashiCorp Vault: Dynamic Secrets

**What you'll learn:** Vault's KV engine, its database secrets engine, and dynamic secrets — unique,
automatically-expiring, per-instance database credentials — replacing one shared static password with
credentials Vault generates and revokes on its own.

**Prerequisites:** Docker + Docker Compose, the [Vault CLI](https://developer.hashicorp.com/vault/install), `psql`, Python 3.11+, `pip`.

**Related tutorial:** [Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam)

This is a **guided-practice example**, continuing directly from
[`secret-scanning/pre-commit-secret-scanning`](../../secret-scanning/pre-commit-secret-scanning/) — see
`QUESTION.md` for the exercise and `ANSWER.md` for the reference walkthrough. Do the exercise yourself
before reading the answer.

## Repository structure

```
init/         — docker-compose.yml (Vault dev server + Postgres), schema.sql, app requirements
start/        — the naive "before" state: checkout-notifier reading orders using one shared, static,
                hardcoded database credential
QUESTION.md   — the exercise: KV basics, the database secrets engine, proving dynamic credentials
                actually expire, then the app fetching its own credential from Vault
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through `docker compose up`, Vault's KV and database secrets
engines, and building `complete/` step by step.

## Clean up

```bash
docker compose -f init/docker-compose.yml down -v
```
