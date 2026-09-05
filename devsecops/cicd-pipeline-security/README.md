# CI/CD pipeline security examples

Companion code for [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`github-actions-hardening`](github-actions-hardening/) | Four real GitHub Actions vulnerabilities in one workflow file — pwn request, mutable action pinning, `curl \| bash`, missing least-privilege permissions |
| [`full-devsecops-pipeline`](full-devsecops-pipeline/) | The capstone: every tool from this series orchestrated into one correctly-ordered, correctly-gated secure pipeline |
| [`gitops-signature-verification`](gitops-signature-verification/) | The second capstone: enforcing signature verification at the cluster's own admission boundary via Kyverno + real ArgoCD, since ArgoCD itself never verifies image provenance |

Every example is independently runnable — see its own README for exact prerequisites and commands.
