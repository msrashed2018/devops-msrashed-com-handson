# Answer / Walkthrough — CIS Kubernetes Benchmark with kube-bench

Reference solution for `QUESTION.md`. Read this after attempting each task yourself — your own kube-bench
output is real and specific to your machine's kind version, so treat this as methodology, not an exact
transcript.

## Task 1-2 — reading and triaging real findings

A default kind cluster commonly fails checks such as: API server audit logging not configured, certain
file permissions on control-plane config files being looser than the benchmark recommends, and etcd
client certificate authentication settings. **The exact list your run produces is the ground truth here,
not any specific check ID written in this document.**

A representative worked triage example, in the shape you should be producing for your own three:

> **Check:** "Ensure that the `--audit-log-path` argument is set" (a real, commonly-flagged control-plane
> check).
> **What it verifies:** whether the API server is configured to write a durable audit log of every
> request made against it.
> **Why it matters:** without an audit log, there's no record of *who did what* to the cluster — exactly
> the "Security Logging & Monitoring Failures" category from the OWASP Top 10 material, applied to the
> Kubernetes control plane itself. If a credential is ever compromised and used to tamper with cluster
> resources, there's no forensic trail to reconstruct what happened.
> **Fixable here?** Yes — this is an API server command-line flag, directly configurable via kind's
> `kubeadmConfigPatches`, and identically configurable on any self-managed kubeadm cluster. **Not
> something you can configure at all on a managed EKS/GKE/AKS control plane** — the cloud provider runs
> and configures the API server process itself.

## Task 3 — fixing one check via kind's config patch

```yaml
# complete/kind-config.yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
nodes:
  - role: control-plane
    kubeadmConfigPatches:
      - |
        kind: ClusterConfiguration
        apiServer:
          extraArgs:
            audit-log-path: "/var/log/kubernetes/audit.log"
            audit-log-maxage: "30"
```

```bash
kind delete cluster
kind create cluster --config complete/kind-config.yaml
# re-run kube-bench's master-section checks — the audit-log check should now show [PASS]
```

**Why this specific fix generalizes:** the pattern — find the exact flag kube-bench's remediation text
names, add it via whatever mechanism your specific control-plane deployment method exposes for API server
flags (kind's `kubeadmConfigPatches` here; a real kubeadm cluster's own `ClusterConfiguration`; a
Terraform-managed self-hosted control plane's own module inputs) — is the same regardless of environment.
What differs entirely is Task 4's question: whether you have *any* such mechanism available at all.

## Task 4 — the Kubernetes-specific shared responsibility line

**On a fully self-managed cluster (kubeadm on your own VMs, or this kind cluster): you are responsible
for every single one of kube-bench's "master" (control plane) section checks.** You installed, you
configured, and you're accountable for the API server's flags, etcd's configuration, and every file
permission on every control-plane config file — there's no other party in the loop.

**On EKS specifically: AWS is responsible for the entire control plane** — the API server, etcd, the
scheduler, the controller-manager all run inside AWS's own managed infrastructure, which you have no
direct access to configure at the flag level at all. kube-bench's "master" section checks are
**structurally inapplicable** to an EKS cluster for this reason — there's no control-plane node for you
to even run kube-bench against (EKS deliberately doesn't expose one). What remains **your**
responsibility on EKS is everything kube-bench's "node" section checks (your worker nodes' kubelet
configuration, since you do manage those, whether via managed node groups or self-managed EC2 instances)
and the policies section (RBAC, Pod Security Standards, NetworkPolicy — everything covered in the
`cluster-hardening` demo, none of which AWS can configure on your behalf, since it's about *your*
workloads' access model, not the control plane's internals).

**The single sentence worth having ready for an interview:** "kube-bench's control-plane checks matter
enormously on a self-managed cluster and are almost entirely inapplicable on a managed service like EKS
— not because the risk disappears, but because responsibility for it moved to the cloud provider; what
never moves, on any Kubernetes flavor, is your own responsibility for RBAC, Pod Security, network
policy, and what actually runs inside your own workloads." This is the shared responsibility model from
earlier in this course, made concrete and specific to exactly one technology.

## See also

The tutorial's own [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
chapter's full security checklist, and
[Fundamentals & Shift-Left](https://craftops.msrashed.com/tutorials/devsecops/01-fundamentals-and-shift-left)'s
Shared Responsibility Model section for the general (non-Kubernetes-specific) version of this reasoning.
