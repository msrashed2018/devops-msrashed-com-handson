# Policy-as-code examples

OPA/Rego as a general-purpose policy engine, beyond its Kubernetes-admission-control use in
`kubernetes-security/cluster-hardening`. Ties to [Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)'s
"security as code" concept.

| Example | Pattern |
|---|---|
| [`opa-deep-dive`](opa-deep-dive/) | `opa eval` against Terraform plans, Conftest against Kubernetes/Dockerfile, and OPA as a standalone authorization microservice (the Netflix/Atlassian/Yelp pattern) |

Every example is independently runnable — see its own README for exact prerequisites and commands.
