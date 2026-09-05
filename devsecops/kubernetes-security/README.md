# Kubernetes security examples

Companion code for [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`cluster-hardening`](cluster-hardening/) | RBAC least privilege, Pod Security Standards, default-deny NetworkPolicy, and OPA Gatekeeper — combined into one realistic hardening pass |
| [`kyverno-policies`](kyverno-policies/) | Kyverno's validate/mutate/generate policies — YAML-native, and an honest comparison against OPA Gatekeeper |
| [`kube-bench-cis-scan`](kube-bench-cis-scan/) | CIS Kubernetes Benchmark auditing with kube-bench, and exactly where the Kubernetes shared-responsibility line falls on a managed vs. self-managed cluster |
| [`falco-runtime-detection`](falco-runtime-detection/) | Behavior-based runtime threat detection — what Falco catches that prevention-only controls structurally can't |
| [`trivy-cluster-scan`](trivy-cluster-scan/) | Whole-cluster scanning with `trivy k8s` — vulnerabilities, misconfigurations, RBAC, and exposed secrets in one command, mapped to the CIS Kubernetes Benchmark |

Every example is independently runnable — see its own README for exact prerequisites and commands.
