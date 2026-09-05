# Exercise — Runtime Security Detection with Falco

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)'s
runtime security material — Falco is the one tool in this entire series whose job is **detecting**
anomalous behavior *while it's happening*, rather than preventing a known bad pattern beforehand.

> [!NOTE]
> This exercise needs a Linux kernel 5.8+ for Falco's modern eBPF driver (the default on most current
> Linux hosts and CI runners). If your environment can't meet this, read `ANSWER.md` for the full worked
> example instead of running it live — the reasoning is the point of this exercise as much as the
> mechanics.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — install Falco and confirm it's watching

```bash
kind create cluster
helm repo add falcosecurity https://falcosecurity.github.io/charts
helm repo update
helm install falco falcosecurity/falco \
  --namespace falco --create-namespace \
  --set driver.kind=modern_ebpf \
  --set collectors.kubernetes.enabled=true

kubectl -n falco wait --for=condition=ready pod -l app.kubernetes.io/name=falco --timeout=180s
kubectl -n falco logs -l app.kubernetes.io/name=falco -f
```

Leave that log stream running in one terminal for the rest of this exercise.

## Task 2 — trigger a real default rule

```bash
kubectl apply -f start/checkout-service.yaml
kubectl wait --for=condition=ready pod/checkout-service --timeout=60s

# simulate exactly the scenario from the tutorial's own worked example:
# "a shell was spawned inside a container that normally never spawns shells"
kubectl exec -it checkout-service -- /bin/sh
```

Watch the Falco log stream in your other terminal — confirm a `Terminal shell in container` (or similarly
named) `WARNING`-priority alert fires in real time, the moment you run the `exec`. Note exactly what
information the alert includes (which container, which command, which user).

## Task 3 — write a custom rule specific to this app

The tutorial's own example Falco rule watches for an unexpected shell. Write a **more specific** custom
rule in `complete/custom-rules.yaml`: alert if any process inside the `checkout-service` container
attempts to **read a file matching `*.aws/credentials*`** — simulating detection of an attacker trying to
steal AWS credentials that might be mounted or cached inside a compromised container.

```bash
helm upgrade falco falcosecurity/falco \
  --namespace falco \
  --set driver.kind=modern_ebpf \
  --set collectors.kubernetes.enabled=true \
  --set-file customRules.custom-rules\\.yaml=complete/custom-rules.yaml
```

Trigger it:

```bash
kubectl exec checkout-service -- sh -c "mkdir -p /root/.aws && cat /root/.aws/credentials 2>/dev/null || echo fake > /root/.aws/credentials && cat /root/.aws/credentials"
```

Confirm your custom rule fires with a clear, specific alert message — not just the generic shell-spawn
warning from Task 2.

## Task 4 — reasoning: why does this matter given everything else in this series?

Write down your own answer, specifically: this whole course has covered RBAC, Pod Security Standards,
NetworkPolicy, admission control (OPA/Kyverno), image scanning, SAST, SCA, and secrets management — a lot
of prevention. **What can Falco detect that all of that prevention, applied perfectly, still can't stop?**
Be specific — not "defense in depth" as a slogan, but the actual category of threat this layer uniquely
addresses.

## Acceptance criteria — you're done when:

- [ ] Falco is running and its logs are streaming.
- [ ] A real `kubectl exec` shell into `checkout-service` triggers a real default Falco alert, and you've
  noted what information it includes.
- [ ] Your custom rule fires specifically on the simulated AWS-credentials-read attempt, with a distinct
  message from the generic shell alert.
- [ ] You have a specific, non-generic written answer to Task 4.
