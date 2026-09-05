# Answer / Walkthrough — CIS Docker Benchmark with Docker Bench for Security

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 2 — the Docker socket mechanism

**Exact mechanism, not just "it's risky":** the Docker daemon (`dockerd`) normally runs as **root** on
the host, and `/var/run/docker.sock` is the Unix socket the Docker CLI itself uses to talk to that
daemon. Anyone (or anything) with access to that socket can issue **any** Docker API call the daemon
supports — including "start a new container, with the host's root filesystem bind-mounted in, running as
root, with no restrictions at all." A process inside the `log-collector` container with the socket
mounted in can therefore trivially do:

```bash
docker -H unix:///var/run/docker.sock run -v /:/host --privileged --rm -it alpine chroot /host sh
```

...and now has an interactive root shell on the **actual host machine**, not the container. This isn't a
theoretical escalation path — it's a single, well-known command, and it's exactly why mounting the
Docker socket into any container that doesn't have an explicit, narrow, audited reason to orchestrate
other containers (a CI runner's own Docker-in-Docker setup, with its own separate hardening) is
functionally equivalent to running that container as unrestricted host root from the start, regardless
of any other security setting applied to it.

`pid: host` is a related but distinct problem: it lets the container's processes see and interact with
**every process on the host**, including sending signals to them — a much broader visibility/attack
surface than the container's own process tree alone. `privileged: true` disables nearly all of Docker's
default container isolation (capability restrictions, device access controls, seccomp/AppArmor
confinement) in one flag — it's the single broadest "give this container the same power as the host"
setting Docker exposes.

## Task 3 — the fixed compose file

```yaml
# complete/docker-compose.yml
services:
  log-collector:
    image: alpine:3.20
    command: ["sleep", "infinity"]
    mem_limit: 256m
    cpus: 0.5
    security_opt:
      - no-new-privileges:true
    read_only: true
```

Removing `privileged`, `pid: host`, and the socket mount closes the specific escalation path from Task
2 entirely — there is no longer any way for this container to reach the host's Docker daemon or process
namespace at all. `mem_limit`/`cpus` bound how much of the host's resources a single misbehaving or
compromised container can consume (directly the cgroups mechanism from the tutorial's container-isolation
material), `no-new-privileges:true` blocks a process from gaining more privileges than it started with
(e.g., via a setuid binary), and `read_only: true` means even a compromised process inside the container
can't modify the container's own filesystem to persist a foothold.

## Task 4 — CI wiring

```yaml
# complete/.github/workflows/docker-bench.yml
name: Docker Bench for Security
on:
  schedule:
    - cron: "0 4 * * *"   # daily, 04:00 UTC
  workflow_dispatch:

permissions:
  contents: read

jobs:
  docker-bench:
    runs-on: ubuntu-latest
    steps:
      - name: Run Docker Bench for Security
        run: |
          docker run --rm --net host --pid host --userns host --cap-add audit_control \
            -e DOCKER_CONTENT_TRUST=$DOCKER_CONTENT_TRUST \
            -v /etc:/etc:ro \
            -v /var/lib:/var/lib:ro \
            -v /var/run/docker.sock:/var/run/docker.sock:ro \
            -v /usr/lib/systemd:/usr/lib/systemd:ro \
            --label docker_bench_security \
            docker/docker-bench-security | tee docker-bench-report.txt

      - name: Upload report
        if: always()
        uses: actions/upload-artifact@834a144ee995460fba8ed112a2fc961b36a5ec5 # v4.3.6
        with:
          name: docker-bench-report
          path: docker-bench-report.txt
```

**Why this runs on a schedule, not per-PR:** Docker Bench audits the **runner's own Docker daemon and
currently running containers** — it has nothing meaningful to say about a specific pull request's code
changes, which is exactly why it doesn't fit the SAST/SCA "gate every PR" pattern from earlier in this
course. A daily scheduled run catches host-level drift (a daemon config change, a container someone
started with dangerous flags) on its own timeline, independent of any specific code change.

**A genuine irony worth naming explicitly, tying back to Task 2:** the official Docker Bench container
itself needs `/var/run/docker.sock` mounted **read-only** to inspect the daemon and running containers at
all — this is a legitimate, narrow, audited exception to the Task 2 lesson (a security *auditing* tool
genuinely needs to inspect Docker state, mounted read-only specifically so it can observe but not
issue arbitrary commands), not a contradiction of it. The distinction that matters: a **read-only** mount
used by a **trusted, purpose-built auditing tool** is a materially different risk than a **read-write**
mount handed to an arbitrary application container for no clearly justified reason.

## See also

The tutorial's own [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
chapter's "Container Runtime Isolation" section covers namespaces/cgroups/seccomp in full depth.
