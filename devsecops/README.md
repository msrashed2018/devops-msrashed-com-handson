# DevSecOps hands-on labs

Companion, guided-practice code for the [DevSecOps tutorial series](https://craftops.msrashed.com/tutorials/devsecops)
on craftops.msrashed.com (domain: Security & Compliance). Unlike most examples in this repo, these are
**guided-practice examples** — each one has a `QUESTION.md` (the exercise) and an `ANSWER.md` (the
reference walkthrough) instead of a pre-built `complete/`. You do the work; the tutorial and this repo's
`README.md`/`QUESTION.md` files are the guide. See `.claude/rules/example-structure.md` for the pattern.

This topic gets its own fully-separated top-level folder (rather than nesting under
`security-compliance/`) because it spans this many technology folders on its own.

## Status legend

✅ built and ready to work through · ⏳ planned, not yet scaffolded

## Catalog

Chapter key (linked once here, referenced by short name in the table below): [Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left) ·
[SAST/DAST/SCA](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca) ·
[Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security) ·
[Secrets Management & IAM](https://craftops.msrashed.com/tutorials/devsecops/04-secrets-management-and-iam) ·
[CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) ·
[Compliance & Cheat Sheet](https://craftops.msrashed.com/tutorials/devsecops/06-compliance-and-cheatsheet)

| # | Technology | Example | Status | Tutorial chapter | Tools |
|---|---|---|---|---|---|
| 1 | [`secret-scanning`](secret-scanning/) | [`pre-commit-secret-scanning`](secret-scanning/pre-commit-secret-scanning/) | ✅ | Fundamentals & Shift-Left / Secrets Management & IAM | gitleaks, trufflehog |
| 2 | [`sast`](sast/) | [`semgrep-sast-scan`](sast/semgrep-sast-scan/) | ✅ | SAST/DAST/SCA | Semgrep |
| 3 | [`sast`](sast/) | [`sonarqube-quality-gate`](sast/sonarqube-quality-gate/) | ✅ | SAST/DAST/SCA | SonarQube |
| 4 | [`sca`](sca/) | [`dependency-vulnerability-scanning`](sca/dependency-vulnerability-scanning/) | ✅ | SAST/DAST/SCA | npm audit, pip-audit, Dependabot |
| 5 | [`dast`](dast/) | [`zap-baseline-scan`](dast/zap-baseline-scan/) | ✅ | SAST/DAST/SCA | OWASP ZAP |
| 6 | [`container-security`](container-security/) | [`image-scanning-and-hardening`](container-security/image-scanning-and-hardening/) | ✅ | Container & Kubernetes Security | Trivy |
| 7 | `container-security` | [`cis-docker-benchmark`](container-security/cis-docker-benchmark/) | ✅ | beyond the tutorial | Docker Bench for Security |
| 8 | [`kubernetes-security`](kubernetes-security/) | [`cluster-hardening`](kubernetes-security/cluster-hardening/) | ✅ | Container & Kubernetes Security | RBAC, Pod Security Standards, NetworkPolicy, OPA Gatekeeper |
| 9 | `kubernetes-security` | [`kyverno-policies`](kubernetes-security/kyverno-policies/) | ✅ | beyond the tutorial | Kyverno |
| 10 | `kubernetes-security` | [`kube-bench-cis-scan`](kubernetes-security/kube-bench-cis-scan/) | ✅ | beyond the tutorial | kube-bench |
| 11 | `kubernetes-security` | [`falco-runtime-detection`](kubernetes-security/falco-runtime-detection/) | ✅ | Container & Kubernetes Security (advanced) | Falco |
| 12 | [`policy-as-code`](policy-as-code/) | [`opa-deep-dive`](policy-as-code/opa-deep-dive/) | ✅ | Fundamentals & Shift-Left / Container & Kubernetes Security | OPA/Rego, Conftest — `opa eval`, config testing, and OPA as a standalone authz microservice (the Netflix/Atlassian/Yelp pattern) |
| 13 | [`secrets-management`](secrets-management/) | [`vault-dynamic-secrets`](secrets-management/vault-dynamic-secrets/) | ✅ | Secrets Management & IAM | HashiCorp Vault |
| 14 | `secrets-management` | [`sops-git-encryption`](secrets-management/sops-git-encryption/) | ✅ | beyond the tutorial | Mozilla SOPS, age |
| 15 | `secrets-management` | [`external-secrets-operator`](secrets-management/external-secrets-operator/) | ✅ | beyond the tutorial | External Secrets Operator |
| 16 | [`iac-scanning`](iac-scanning/) | [`terraform-misconfig-scanning`](iac-scanning/terraform-misconfig-scanning/) | ✅ | CI/CD & Supply Chain Security | tfsec, Checkov |
| 17 | [`supply-chain-security`](supply-chain-security/) | [`sbom-and-artifact-signing`](supply-chain-security/sbom-and-artifact-signing/) | ✅ | CI/CD & Supply Chain Security | Syft, cosign/Sigstore |
| 18 | [`cicd-pipeline-security`](cicd-pipeline-security/) | [`github-actions-hardening`](cicd-pipeline-security/github-actions-hardening/) | ✅ | CI/CD & Supply Chain Security | GitHub Actions |
| 19 | `cicd-pipeline-security` | [`full-devsecops-pipeline`](cicd-pipeline-security/full-devsecops-pipeline/) (capstone) | ✅ | CI/CD & Supply Chain Security | everything above, one GitHub Actions workflow |
| 20 | [`cloud-compliance`](cloud-compliance/) | [`aws-prowler-scan`](cloud-compliance/aws-prowler-scan/) | ✅ | Compliance & Cheat Sheet | Prowler |
| 21 | `supply-chain-security` | [`dependency-track-continuous-monitoring`](supply-chain-security/dependency-track-continuous-monitoring/) | ✅ | beyond the tutorial | Dependency-Track |
| 22 | `sca` | [`snyk-vulnerability-management`](sca/snyk-vulnerability-management/) | ✅ | beyond the tutorial | Snyk |
| 23 | `supply-chain-security` | [`github-native-attestation`](supply-chain-security/github-native-attestation/) | ✅ | beyond the tutorial | GitHub Artifact Attestations |
| 24 | `kubernetes-security` | [`trivy-cluster-scan`](kubernetes-security/trivy-cluster-scan/) | ✅ | beyond the tutorial | Trivy (`trivy k8s`) |
| 25 | `cicd-pipeline-security` | [`gitops-signature-verification`](cicd-pipeline-security/gitops-signature-verification/) | ✅ | beyond the tutorial | cosign, Kyverno, ArgoCD |

**Also see:** [`questions.md`](https://craftops.msrashed.com/tutorials/devsecops/questions) for the
tutorial's own interview-style self-check questions, and the
[Security & Compliance cheat sheets](https://craftops.msrashed.com/cheatsheets) for per-tool flag
references (gitleaks, trufflehog, semgrep, owasp-zap, trivy, tfsec, checkov, conftest, syft, cosign,
falco, snyk, sonar-scanner, grype, opa) — each example's own README links the specific ones it uses.

Every example is independently runnable — see its own README for exact prerequisites and commands.
