# Answer / Walkthrough — OPA Deep Dive

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — Terraform plan gate

```rego
# complete/policy/terraform.rego
package terraform

deny[msg] {
    resource := input.resource_changes[_]
    resource.type == "aws_s3_bucket_acl"
    resource.change.after.acl == "public-read"
    msg := sprintf("S3 bucket ACL '%s' must not be public-read", [resource.address])
}

deny[msg] {
    resource := input.resource_changes[_]
    resource.type == "aws_security_group"
    ingress := resource.change.after.ingress[_]
    ingress.from_port <= 22
    ingress.to_port >= 22
    ingress.cidr_blocks[_] == "0.0.0.0/0"
    msg := sprintf("Security group '%s' allows SSH (port 22) from 0.0.0.0/0", [resource.address])
}
```

```bash
opa eval --data complete/policy/terraform.rego --input start/tfplan.json "data.terraform.deny" --format pretty
```

Expect both messages in the output array. Note the shape: this rule reads `input.resource_changes`,
matching Terraform's own `terraform show -json` plan schema — `opa eval` doesn't know anything about
Terraform specifically, it's just evaluating Rego against whatever JSON document you hand it. That
generality is the whole point: the same `opa eval` invocation works against a Kubernetes manifest
converted to JSON, an AWS CloudFormation template, or any other structured document your organization
needs to gate.

## Task 2 — Conftest

```rego
# complete/policy/k8s.rego
package main

deny[msg] {
    input.kind == "Deployment"
    container := input.spec.template.spec.containers[_]
    endswith(container.image, ":latest")
    msg := sprintf("container '%s' uses the disallowed ':latest' tag", [container.name])
}
```

```rego
# complete/policy/docker.rego
package main

deny[msg] {
    input[i].Cmd == "user"
    count(input) > 0
} {
    # Conftest's Dockerfile parser exposes each instruction as an object;
    # this rule flags when NO "user" instruction exists anywhere at all.
    not user_instruction_present
    msg := "Dockerfile has no USER instruction — the image will run as root"
}

user_instruction_present {
    input[_].Cmd == "user"
}
```

```bash
conftest test --policy complete/policy start/k8s-deployment.yaml
# FAIL - container 'orders-api' uses the disallowed ':latest' tag

conftest test --policy complete/policy start/Dockerfile
# FAIL - Dockerfile has no USER instruction — the image will run as root
```

**The point of doing this alongside Task 1, not instead of it:** Conftest and raw `opa eval` are the
*same* Rego evaluation engine, just packaged for different workflows — Conftest adds config-file-format
awareness (it knows how to parse a Dockerfile or a Kubernetes manifest into the JSON structure your Rego
rules see), while `opa eval` is the lower-level primitive you'd reach for when you're already producing
JSON yourself (like a Terraform plan). Recognizing them as the same underlying tool, not two unrelated
products, is exactly the "one policy engine, several integrations" point of this whole exercise.

## Task 3 — OPA as an authorization microservice

```rego
# complete/policy/authz.rego
package httpapi.authz

default allow = false

allow {
    input.method == "GET"
    startswith(input.path, "/orders/")
}

allow {
    input.method == "DELETE"
    startswith(input.path, "/orders/")
    input.role == "admin"
}
```

```bash
opa run --server --addr localhost:8181 complete/policy/authz.rego &

curl -s localhost:8181/v1/data/httpapi/authz/allow -d '{"input": {"method": "DELETE", "path": "/orders/1001", "role": "viewer"}}'
# {"result":false}

curl -s localhost:8181/v1/data/httpapi/authz/allow -d '{"input": {"method": "DELETE", "path": "/orders/1001", "role": "admin"}}'
# {"result":true}
```

`complete/orders_api.py`:

```python
"""orders-api: authorization decisions delegated entirely to OPA."""

import requests
from flask import Flask, jsonify, request

app = Flask(__name__)
OPA_URL = "http://localhost:8181/v1/data/httpapi/authz/allow"

ORDERS = {
    "1001": {"customer": "alice@example.com", "status": "shipped"},
    "1002": {"customer": "bob@example.com", "status": "pending"},
}


def opa_allows(method: str, path: str, role: str) -> bool:
    response = requests.post(
        OPA_URL,
        json={"input": {"method": method, "path": path, "role": role}},
        timeout=1,
    )
    return response.json().get("result", False)


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/orders/<order_id>")
def get_order(order_id: str):
    role = request.headers.get("X-Role", "viewer")
    if not opa_allows("GET", f"/orders/{order_id}", role):
        return {"error": "forbidden"}, 403
    order = ORDERS.get(order_id)
    if not order:
        return {"error": "not found"}, 404
    return jsonify(order)


@app.delete("/orders/<order_id>")
def delete_order(order_id: str):
    role = request.headers.get("X-Role", "viewer")
    if not opa_allows("DELETE", f"/orders/{order_id}", role):
        return {"error": "forbidden"}, 403
    ORDERS.pop(order_id, None)
    return {"deleted": order_id}


if __name__ == "__main__":
    app.run(port=8080)
```

```bash
curl -i -X DELETE localhost:8080/orders/1001 -H "X-Role: viewer"
# HTTP/1.1 403 FORBIDDEN
curl -i -X DELETE localhost:8080/orders/1001 -H "X-Role: admin"
# HTTP/1.1 200 OK
```

**This is the exact pattern real organizations run in production** — Netflix, Atlassian, and Yelp are
all documented running OPA as a sidecar or shared service next to application microservices specifically
to decouple authorization from application code, and it's the same underlying mechanism behind OPA's
Envoy `ext_authz` integration used in many service meshes: a proxy intercepts every request and asks OPA
"allow or deny?" before the application code ever runs.

## Task 4 — why decouple authorization into OPA

**The concrete advantages over `if role != "admin": return 403` scattered through handler code, at real
organizational scale (the 40-microservices-in-4-languages framing from the question):**

1. **One policy, enforced consistently across every language.** `if role != "admin"` written once in a
   Python service and once in a Go service and once in a Java service is three separate implementations
   of the same rule that can silently drift apart over time — a bug fix in one doesn't propagate to the
   others. A single Rego policy, served over OPA's language-agnostic REST API, is enforced identically
   everywhere, regardless of what each service is written in.
2. **Testable and reviewable independent of application code.** Task 3 validated the policy directly
   against OPA's API before touching `orders_api.py` at all — a security or platform team can write,
   test, and review authorization logic as its own small, focused artifact, without needing to read (or
   have write access to) every application's actual codebase.
3. **Auditable, version-controlled, and centrally updatable.** A policy change (e.g., adding a new role)
   is one Rego file change, deployed to the OPA instances every service already calls — not a
   coordinated code change and redeploy across 40 separate services.
4. **Consistent with "security as code" from earlier in this course.** Authorization logic scattered
   through `if` statements across dozens of codebases is exactly the "policy lives in someone's head, or
   in a PDF, or copy-pasted inconsistently" problem this course's "security as code" material warns
   about — centralizing it in one engine, one language, one place to review, is the same principle
   applied to authorization specifically.

**The honest tradeoff, worth naming too:** this adds a real network hop (or at minimum a local
inter-process call) to every authorized request, and a new operational dependency (OPA itself must be
running, healthy, and reachable) — for a single small internal tool, hardcoded `if` logic is genuinely
simpler and has fewer moving parts. The decoupled-policy-engine pattern earns its complexity at
organizational scale (many services, many teams, a genuine need for consistent, centrally-auditable
policy), not for every single app regardless of size.

## See also

[opa cheat sheet](https://craftops.msrashed.com/cheatsheets/opa) for Rego syntax reference, and the
[`kubernetes-security/cluster-hardening`](../../kubernetes-security/cluster-hardening/) demo for OPA's
fourth major integration — Kubernetes admission control via Gatekeeper.
