# Exercise — Capstone: Enforcing Signature Verification at GitOps Deploy Time

**Covers:** everything in this series' supply-chain-security material, applied at the one point it was never actually enforced yet: **the moment a workload is deployed**. This exercise directly extends [`supply-chain-security/sbom-and-artifact-signing`](../../supply-chain-security/sbom-and-artifact-signing/) (signing an image) and [`kubernetes-security/kyverno-policies`](../../kubernetes-security/kyverno-policies/) (Kyverno validate rules), and reuses the real `cicd-delivery/gitops-argocd` App-of-Apps example already in this repo — read that example's own README first if you haven't already, since this demo assumes you're comfortable with the basic ArgoCD workflow it teaches.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Why this matters (tying back to the tutorial's own capstone blueprint)

The [`cicd-pipeline-security/full-devsecops-pipeline`](../full-devsecops-pipeline/) capstone's `policy-gate` job verifies a signature **inside the CI pipeline**, right before a deploy step runs. This exercise asks the harder, more realistic question: **what actually stops someone from deploying an unsigned or unverified image directly, bypassing that pipeline entirely** — via a manually-edited manifest, a compromised GitOps repo, or simply a mistake? ArgoCD itself has no opinion on this at all: it syncs whatever image reference is sitting in git, signed or not. The real answer is enforcing verification a second time, independently, **at the cluster's own admission boundary** — defense in depth, not a single point of trust.

## Task 1 — stand up ArgoCD, Kyverno, and deploy the naive (unsigned) app

Follow `init/README.md` to stand up the cluster with ArgoCD and Kyverno installed, then:

```bash
kubectl apply -f start/argocd-app.yaml
kubectl get application checkout-service -n argocd -w
```

Confirm ArgoCD syncs `start/manifests/deployment.yaml` successfully and the `checkout-service` pod comes up — **with zero verification of the image at all**. This is the actual gap.

## Task 2 — sign an image with cosign

```bash
cosign generate-key-pair
docker pull nginxdemos/hello:1.6.0
docker tag nginxdemos/hello:1.6.0 <a-registry-you-can-push-to>/checkout-service:signed
docker push <a-registry-you-can-push-to>/checkout-service:signed
cosign sign --key cosign.key <a-registry-you-can-push-to>/checkout-service:signed
```

(Any registry you can push to works — Docker Hub, GHCR, or a local `kind`-reachable registry. The point of this step is having one real image you've actually signed with a key you control, to contrast against `start/`'s unsigned public image.)

## Task 3 — write a Kyverno policy requiring a valid signature

Write `complete/policies/verify-checkout-signature.yaml` — a Kyverno `ClusterPolicy` using `verifyImages`, requiring any image deployed into the `checkout` namespace to carry a valid signature from your `cosign.pub` public key. Start in **audit mode** (`validationFailureAction: Audit`) first — a real, deliberate rollout practice: audit mode surfaces which currently-running images would fail, without breaking anything yet, giving you a chance to review before actually blocking deployments.

```bash
kubectl apply -f complete/policies/verify-checkout-signature.yaml
kubectl get policyreport -n checkout
```

Confirm the existing, unsigned `checkout-service` deployment from Task 1 shows up as a **failing** entry in the policy report — while still running, since audit mode doesn't block anything yet.

## Task 4 — switch to enforce mode, and watch the naive deploy actually break

```bash
# edit complete/policies/verify-checkout-signature.yaml:
# validationFailureAction: Enforce
kubectl apply -f complete/policies/verify-checkout-signature.yaml

kubectl delete pod -n checkout -l app=checkout-service
kubectl get pods -n checkout -w
```

Confirm the pod **fails to be recreated** — Kyverno's admission webhook now rejects it outright. Check ArgoCD:

```bash
kubectl get application checkout-service -n argocd
```

**Write down what you observe about ArgoCD's own reported status.** ArgoCD itself never ran any verification logic at all — write down, specifically, what this tells you about where the real enforcement boundary actually lives in this architecture.

## Task 5 — fix it: point the GitOps repo at the signed image

Build `complete/manifests/deployment.yaml` referencing the image you actually signed in Task 2, and `complete/argocd-app.yaml` pointing at it. Sync it and confirm the pod comes up successfully this time — Kyverno allows it because the signature actually verifies.

## Acceptance criteria — you're done when:

- [ ] The naive `start/` deployment syncs and runs with zero verification, proving the gap exists.
- [ ] Audit mode surfaces the unsigned deployment as a failing policy report entry without blocking it.
- [ ] Enforce mode actually blocks the unsigned image from being (re)scheduled.
- [ ] You've written down what ArgoCD's own status showed, and what that tells you about where enforcement really lives.
- [ ] `complete/manifests/deployment.yaml` references a genuinely signed image, and it's successfully admitted.
