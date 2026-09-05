# Exercise — CIS Kubernetes Benchmark with kube-bench

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)'s
Kubernetes security checklist, plus a direct callback to
[Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)'s
**shared responsibility model** — this exercise is exactly where that concept becomes concrete for
Kubernetes specifically.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — run kube-bench against a real (local) cluster

```bash
kind create cluster --config init/kind-config.yaml

# kind's control plane runs inside a Docker container, not a normal node —
# exec kube-bench directly inside it rather than the standard Job approach
docker cp $(which kube-bench 2>/dev/null || echo "kube-bench") kind-control-plane:/kube-bench 2>/dev/null || true
docker exec -it kind-control-plane sh -c \
  "curl -sL https://github.com/aquasecurity/kube-bench/releases/latest/download/kube-bench_linux_amd64.tar.gz | tar xz -C /usr/local/bin && kube-bench run --targets=master,node,etcd,policies"
```

Read the actual output — expect a real, substantial number of `[FAIL]` results even on this
freshly-created cluster. This is normal and expected for a default kind cluster; the exercise is in
understanding and triaging them, not being surprised they exist.

## Task 2 — triage three real `[FAIL]` results

Same discipline as the Prowler compliance-scanning demo, applied to Kubernetes' own CIS benchmark. For
**three** genuinely different failing checks from your own output, write down:

1. What the check is actually verifying (read kube-bench's own description, not just the check ID).
2. Why it matters — the concrete attack it's defending against.
3. **Is this something a kind cluster (or any self-managed/kubeadm cluster) can actually be configured to
   fix?** Or does fixing it require control over the control plane in a way a *managed* Kubernetes
   service (EKS, GKE, AKS) simply doesn't expose to you at all?

## Task 3 — actually fix one, via kind's config patching

Pick one check from Task 2 that genuinely IS fixable via a control-plane flag (a common one: ensuring
the API server's `--anonymous-auth` flag or a specific audit-logging flag is set correctly). Research the
exact flag kube-bench's own remediation text recommends, then add it via kind's `kubeadmConfigPatches`
mechanism in `complete/kind-config.yaml`, recreate the cluster, and confirm that specific check now shows
`[PASS]`.

## Task 4 — connect this to the shared responsibility model

Write a short, specific answer: **on a fully self-managed Kubernetes cluster (kubeadm on your own VMs),
who is responsible for every one of kube-bench's "master" section checks — you, or a cloud provider?**
**On EKS specifically, who is responsible for those same checks?** Name the actual shared-responsibility
line for Kubernetes specifically, not just the general cloud version from earlier in this course.

## Acceptance criteria — you're done when:

- [ ] You have a real kube-bench run against a real (local) cluster, with real `[FAIL]` results.
- [ ] You've triaged three failing checks: what it verifies, why it matters, and whether it's fixable in
  a self-managed context vs. a managed one.
- [ ] You've fixed at least one check via a kind config patch and confirmed it now passes.
- [ ] You have a specific, correct answer to Task 4's shared-responsibility question for Kubernetes
  specifically (not a restatement of the general cloud version).
