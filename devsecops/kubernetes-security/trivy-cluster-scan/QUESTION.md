# Exercise — Whole-Cluster Scanning with `trivy k8s`

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security) — Trivy's cluster-wide scanning mode, which combines vulnerability scanning, misconfiguration detection, RBAC assessment, and exposed-secret detection into a single command against a **live, running cluster**, rather than one artifact at a time (see [`container-security/image-scanning-and-hardening`](../../container-security/image-scanning-and-hardening/) for the single-image case this demo goes beyond).

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

`start/workloads.yaml` deploys four real, distinct problems across two namespaces: an old container image with genuine CVEs, a pod with no security hardening at all, an access-key-shaped value sitting in a plaintext ConfigMap instead of a Secret, and a ServiceAccount bound to `cluster-admin` — deliberately spread across separate workloads and namespaces, because the actual point of this exercise is answering "what does our whole cluster look like right now" from one command, not auditing one manifest at a time.

## Task 1 — stand up the cluster and deploy the workloads

```bash
kind create cluster
kubectl apply -f start/workloads.yaml
kubectl -n checkout wait --for=condition=available --timeout=120s deployment/checkout-service
```

## Task 2 — run a whole-cluster scan

```bash
trivy k8s cluster --report summary
```

Confirm the summary output covers **all four** problem categories in one run: image vulnerabilities (on `checkout-service`'s image), misconfigurations (the root-running `reporting-worker` pod), a secret-shaped finding (the ConfigMap), and an RBAC finding (the cluster-admin binding) — across both namespaces, without you telling Trivy where to look for each one individually.

## Task 3 — drill in, and map to a compliance framework

```bash
trivy k8s cluster --report all --scanners vuln,misconfig,rbac,secret
```

Read the full, non-summarized output for each category. Then run:

```bash
trivy k8s cluster --compliance k8s-cis
```

Confirm this maps at least one of your findings to a specific CIS Kubernetes Benchmark control — the same underlying benchmark the `kubernetes-security/kube-bench-cis-scan` demo audits from the control-plane/node angle; Trivy's `--compliance` mode is mapping workload/RBAC-level findings to the same standard from a different angle.

## Task 4 — compare against the per-artifact approach

Write down, specifically: if you had to answer "does anything running in this cluster right now have a critical vulnerability, a dangerous RBAC binding, or an exposed-looking secret" using only `trivy image` (one image at a time) and manual `kubectl get clusterrolebinding` inspection, how many separate commands would that actually take for a cluster with, realistically, 40-50 running workloads across a dozen namespaces? What does `trivy k8s cluster` change about that math?

## Task 5 — fix it, and wire up scheduled scanning

Build `complete/workloads.yaml` fixing all four problems (a current, patched base image; a hardened `securityContext`; the value moved into a real `Secret`; the RBAC binding scoped to least privilege). Confirm `trivy k8s cluster --report summary` against the fixed manifests shows a real reduction in findings.

Write `complete/.github/workflows/cluster-scan.yml` running `trivy k8s cluster` on a schedule against a real cluster (using a `KUBECONFIG` stored as a repository secret), uploading the report as a build artifact — the same "audits live state, doesn't fit a per-PR gate" reasoning already covered for Docker Bench and Prowler elsewhere in this series applies here too; justify in a comment why this is scheduled, not triggered per-PR.

## Acceptance criteria — you're done when:

- [ ] `trivy k8s cluster --report summary` surfaces all four problem categories from a single command.
- [ ] `trivy k8s cluster --compliance k8s-cis` maps at least one finding to a named CIS control.
- [ ] You've written down the concrete command-count comparison from Task 4.
- [ ] `complete/workloads.yaml` fixes all four problems, confirmed by a reduced `trivy k8s cluster` report.
- [ ] `complete/.github/workflows/cluster-scan.yml` exists, runs on a schedule, and its comment explains why.
