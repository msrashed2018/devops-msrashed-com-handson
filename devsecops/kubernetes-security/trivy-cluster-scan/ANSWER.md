# Answer / Walkthrough — Whole-Cluster Scanning with `trivy k8s`

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 2-3 — the whole-cluster summary and compliance mapping

`trivy k8s cluster` works by talking directly to the cluster's own API server (using your current `kubectl` context) to enumerate every running workload, every RBAC object, and every ConfigMap/Secret, then applies the same underlying scanners covered elsewhere in this series (image vulnerability matching, misconfiguration rules, secret-pattern detection) across everything it finds — in one pass, rather than requiring you to already know which fifty resources to point a per-artifact tool at individually. Expect the summary to show: a CRITICAL/HIGH vulnerability count against `node:18-buster` (the same EOL-base-image issue from the `sca/snyk-vulnerability-management` demo, this time caught cluster-wide rather than at build time), a misconfiguration on `reporting-worker` (no `securityContext`, running as root), a secret-pattern match on the `reporting-config` ConfigMap's `AKIA...` value, and an RBAC finding on the `reporting-sa-cluster-admin` binding.

`--compliance k8s-cis` re-presents a subset of these same underlying findings, grouped and labeled against specific CIS Kubernetes Benchmark control numbers — the RBAC and pod-security findings map naturally onto CIS controls covering exactly those categories. This is the same benchmark the `kubernetes-security/kube-bench-cis-scan` demo audits from the **control-plane and node configuration** angle; Trivy's `--compliance` mode covers the complementary **workload and RBAC** angle of the same standard — together, the two demos give a genuinely complete CIS Kubernetes Benchmark picture across both halves of what the benchmark actually covers.

## Task 4 — the actual math

For a cluster with 40-50 running workloads across a dozen namespaces, answering "does anything have a critical vulnerability, a dangerous RBAC binding, or an exposed-looking secret" with per-artifact tooling alone would require: one `trivy image` invocation per **distinct image** actually running (not per pod — but still commonly 15-30+ distinct images in a cluster that size), a separate manual review of every `ClusterRoleBinding`/`RoleBinding` object (`kubectl get clusterrolebindings -o yaml` and reading every single one), and a separate pass grep-ing every ConfigMap for secret-shaped values — realistically dozens of separate commands and a meaningful amount of manual cross-referencing to even know which images are currently in use at all. `trivy k8s cluster` collapses this into **one command**, because it enumerates the live cluster state itself rather than requiring you to already have a list of what to check — the same "the tool tells you what exists" value proposition as an SBOM (from the `supply-chain-security` demos) applied to live cluster inventory instead of a single artifact's dependency tree.

## Task 5 — the fix and scheduled scan

```yaml
# complete/workloads.yaml (relevant excerpts)
# checkout-service: patched, minimal base image
image: node:20-slim

# reporting-worker: hardened
securityContext:
  runAsNonRoot: true
  runAsUser: 1000
  allowPrivilegeEscalation: false
  capabilities:
    drop: ["ALL"]

# the AWS-key-shaped value moved into a real Secret, not a ConfigMap
apiVersion: v1
kind: Secret
metadata:
  name: reporting-secret
  namespace: reporting
type: Opaque
stringData:
  AWS_ACCESS_KEY_ID: "AKIAIOSFODNN7EXAMPLE"

# reporting-sa: least-privilege Role instead of cluster-admin
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: reporting-role
  namespace: reporting
rules:
  - apiGroups: [""]
    resources: ["configmaps"]
    verbs: ["get", "list"]
```

```yaml
# complete/.github/workflows/cluster-scan.yml
name: Cluster Security Scan
on:
  schedule:
    - cron: "0 3 * * *"   # daily, 03:00 UTC — see the comment below for why
  workflow_dispatch:

permissions:
  contents: read

jobs:
  trivy-cluster:
    runs-on: ubuntu-latest
    steps:
      - name: Configure kubeconfig
        run: |
          mkdir -p ~/.kube
          echo "${{ secrets.KUBECONFIG_B64 }}" | base64 -d > ~/.kube/config

      # This audits LIVE cluster state (currently running workloads, current
      # RBAC bindings) — there is nothing about a specific pull request's
      # code change for this to gate. A daily scheduled run catches drift
      # (someone applied a risky binding by hand, a workload has been
      # running long enough to accumulate a newly-published CVE) on its own
      # timeline, independent of any code change, exactly like the
      # container-security/cis-docker-benchmark and cloud-compliance/
      # aws-prowler-scan demos elsewhere in this series.
      - name: Run trivy k8s cluster scan
        run: |
          trivy k8s cluster --report summary --format json --output cluster-report.json

      - name: Upload report
        if: always()
        uses: actions/upload-artifact@834a144ee995460fba8ed112a2fc961b36a5ec5 # v4.3.6
        with:
          name: trivy-cluster-report
          path: cluster-report.json
```

## See also

[trivy cheat sheet](https://craftops.msrashed.com/cheatsheets/trivy) for the full CLI reference, including `trivy k8s`'s scanner and format flags.
