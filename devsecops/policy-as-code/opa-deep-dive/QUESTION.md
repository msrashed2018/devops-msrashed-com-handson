# Exercise — OPA Deep Dive: One Policy Engine, Three Integration Patterns

**Covers:** [Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)'s
"security as code" concept, and [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)'s
admission-controller material — but this exercise goes further than either: Open Policy Agent (OPA) is a
**general-purpose policy engine**, not a Kubernetes-only tool. Gatekeeper (covered in the
`kubernetes-security/cluster-hardening` demo) is just *one* of OPA's integrations. This exercise covers
three more, all using the exact same Rego policy language: a CLI evaluation gate for Terraform, a
config-testing tool (Conftest) for Kubernetes/Dockerfile, and OPA running as a **standalone
authorization microservice** — the pattern real companies (Netflix, Atlassian, and Yelp among them) use
to decouple authorization logic from application code entirely, running OPA as a sidecar or shared
service next to every microservice regardless of what language it's written in.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — `opa eval` against a Terraform plan (IaC gate)

Install the `opa` CLI. `start/main.tf` has two real misconfigurations: a publicly-readable S3 bucket, and
a security group open to the entire internet on port 22 (SSH).

```bash
cd start && terraform init && terraform plan -out=tfplan.binary
terraform show -json tfplan.binary > tfplan.json
cd ..
```

Write two Rego rules in `complete/policy/terraform.rego`:

1. Deny any `aws_s3_bucket_acl` resource where `acl` is `public-read` or `public-read-write`.
2. Deny any `aws_security_group` ingress rule where `cidr_blocks` includes `0.0.0.0/0` **and** the port
   range includes port 22.

```bash
opa eval --data complete/policy/terraform.rego --input start/tfplan.json "data.terraform.deny" --format pretty
```

Confirm both violations are reported, with a clear message for each.

## Task 2 — Conftest against Kubernetes YAML and a Dockerfile

Conftest wraps the same Rego engine specifically for testing structured config files — a different
consumption pattern from `opa eval`, worth experiencing directly rather than just reading about.

Install `conftest`. Write:

- `complete/policy/k8s.rego` denying any container `image` ending in `:latest`.
- `complete/policy/docker.rego` denying any Dockerfile with no `USER` instruction (i.e., it would run as
  root).

```bash
conftest test --policy complete/policy start/k8s-deployment.yaml
conftest test --policy complete/policy start/Dockerfile
```

Confirm both fail against `start/`'s files, with Conftest's own readable failure output.

## Task 3 — OPA as a standalone authorization microservice

This is the integration pattern most people never see in a tutorial: OPA running as its **own long-lived
server process**, answering real-time "is this specific request allowed?" questions over a REST API —
completely decoupled from the application's own code and language.

```bash
opa run --server --addr localhost:8181 &
```

Write `complete/policy/authz.rego` implementing: **only a caller with role `admin` may `DELETE`
`/orders/*`; any role may `GET` `/orders/*`.**

```bash
opa run --server --addr localhost:8181 --set decision_logs.console=true &

curl -s localhost:8181/v1/data/httpapi/authz -d '{
  "input": {"method": "DELETE", "path": "/orders/1001", "role": "viewer"}
}' | jq
# expect {"result": false}

curl -s localhost:8181/v1/data/httpapi/authz -d '{
  "input": {"method": "DELETE", "path": "/orders/1001", "role": "admin"}
}' | jq
# expect {"result": true}
```

Test both cases directly against OPA's REST API **before** wiring anything into the app — you should be
able to fully validate the policy logic in isolation, with zero application code involved. This
independent-testability property is itself one of the real reasons teams adopt this pattern.

Now wire it into `complete/orders_api.py`: before handling a `DELETE /orders/<id>` request, the app should
call OPA's REST API with the request's method, path, and a `role` (read from an `X-Role` header for this
exercise, standing in for whatever your real identity system would provide — a verified JWT claim, an
mTLS client identity, etc.), and return `403` if OPA says `false`.

```bash
python complete/orders_api.py &
curl -i -X DELETE localhost:8080/orders/1001 -H "X-Role: viewer"
# expect 403
curl -i -X DELETE localhost:8080/orders/1001 -H "X-Role: admin"
# expect 200
```

## Task 4 — reasoning: why decouple authorization into OPA at all?

Write down your own answer before reading `ANSWER.md`'s: what's the concrete advantage of calling out to
OPA for this decision, versus just writing `if request.headers.get("X-Role") != "admin": return 403, ...`
directly in `delete_order()`? Think about an organization with 40 microservices in 4 different languages,
not just this one small app.

## Acceptance criteria — you're done when:

- [ ] `opa eval` against `start/tfplan.json` reports both the public-bucket and open-SSH violations.
- [ ] `conftest test` fails against both `start/k8s-deployment.yaml` and `start/Dockerfile`, for the
  reasons your policies name.
- [ ] You've tested both the `viewer`-denied and `admin`-allowed cases directly against OPA's REST API,
  independent of the app.
- [ ] `complete/orders_api.py` actually calls OPA per-request and enforces its decision — verified with
  real `curl` calls returning `403` and `200` respectively.
- [ ] You have a written answer to Task 4's design question.
