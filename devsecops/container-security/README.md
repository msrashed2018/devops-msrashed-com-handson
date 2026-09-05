# Container security examples

Companion code for [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`image-scanning-and-hardening`](image-scanning-and-hardening/) | Trivy image scanning, non-root/multi-stage Dockerfile hardening, SBOM generation, CI gating |
| [`cis-docker-benchmark`](cis-docker-benchmark/) | Docker Bench for Security auditing runtime configuration (privileged mode, host PID, Docker socket mounts) — distinct from image-content scanning |

Every example is independently runnable — see its own README for exact prerequisites and commands.
