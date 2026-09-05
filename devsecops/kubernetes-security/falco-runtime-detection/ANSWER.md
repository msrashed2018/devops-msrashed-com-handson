# Answer / Walkthrough — Runtime Security Detection with Falco

Reference solution for `QUESTION.md`. Read this after attempting each task yourself (or as your primary
reference if your environment can't run Falco's eBPF driver).

## Task 1-2 — the default rule firing

Falco's modern eBPF driver (default since Falco 0.40+) is compiled into the binary itself — no kernel
module compilation, no extra kind-node setup, which is exactly why this exercise is practical to run
locally without special privileges beyond what `kind` already needs.

`kubectl exec -it checkout-service -- /bin/sh` triggers Falco's built-in `Terminal shell in container`
rule — a default rule shipped with Falco precisely because an interactive shell being spawned inside a
container that normally just runs `nginx` is exactly the kind of behavioral anomaly this tool exists to
catch. Expect a log line resembling:

```
21:14:02.552837000: Warning A shell was spawned in a container with an attached terminal
(user=root user_loginuid=-1 checkout-service (id=8f2a91c3e412) shell=sh parent=runc
cmdline=sh terminal=34816 container_id=8f2a91c3e412 image=nginxdemos/hello)
```

Note what's actually captured: the exact user, the exact container, the exact command, and the exact
image — real forensic detail an admin can act on immediately, not a vague "something happened" alert.

## Task 3 — the custom rule

```yaml
# complete/custom-rules.yaml
- rule: Read AWS Credentials File In Container
  desc: >
    Detects an attempt to read a file matching an AWS credentials path inside
    a container. A checkout-service container has no legitimate reason to
    read AWS credentials from a local file — any real AWS access this
    service needs should come from workload identity (IRSA), never a
    credentials file.
  condition: >
    open_read and container
    and fd.name glob "*.aws/credentials*"
  output: >
    AWS credentials file read inside container (user=%user.name
    container=%container.name command=%proc.cmdline file=%fd.name)
  priority: CRITICAL
  tags: [credential_access, mitre_ttp_T1552]
```

```bash
helm upgrade falco falcosecurity/falco \
  --namespace falco \
  --set driver.kind=modern_ebpf \
  --set collectors.kubernetes.enabled=true \
  --set-file customRules.custom-rules\.yaml=complete/custom-rules.yaml

kubectl exec checkout-service -- sh -c \
  "mkdir -p /root/.aws && echo fake > /root/.aws/credentials && cat /root/.aws/credentials"
```

Expect a distinct `CRITICAL`-priority alert specifically naming the credentials-file read — a
meaningfully different, more specific and more urgent signal than Task 2's generic shell-spawn warning.
**This is the same "write a rule for your own house-specific concern, on top of the broad built-in
ruleset" pattern already covered for Semgrep's custom rule in the SAST demo** — the built-in rules catch
the general case; a team's own rules catch the exact anti-patterns and specific threats *their*
environment actually cares about.

## Task 4 — what Falco uniquely detects

**The specific, non-generic answer:** every other control in this entire series is a **prevention**
mechanism, built to catch a **known** bad pattern *before* it happens — a SAST rule matching a known
vulnerable code shape, an admission policy rejecting a known-bad configuration, RBAC refusing a
known-excessive permission request. All of that is powerful, but structurally limited to threats someone
already thought to write a rule for.

**Falco detects behavior, not known signatures** — it doesn't need to have seen this exact attack before
to flag it. A genuinely novel exploit chain (a zero-day in some dependency nobody's SCA tool has a CVE
entry for yet, a business-logic flaw no SAST pattern matches, a legitimate-looking credential being
misused in a way that passed every authorization check) can still get through every preventive layer in
this course — but if it results in *anomalous runtime behavior* (an unexpected shell, an unexpected file
read, an unexpected outbound connection), Falco can catch it **while it's happening**, based purely on
"this doesn't match how this workload normally behaves," with zero prior knowledge of the specific attack.
This is precisely the "unknown unknowns" argument from the tutorial's runtime-security material: even a
cluster with flawless RBAC, Pod Security, NetworkPolicy, and admission control (the entire
`cluster-hardening`/`kyverno-policies` demos, applied perfectly) still benefits from a behavioral,
detection-based layer specifically because prevention can never claim to be complete against threats that
haven't been enumerated yet.

## See also

[falco cheat sheet](https://craftops.msrashed.com/cheatsheets/falco) for the full rule-syntax reference.
