# Exercise — CIS Docker Benchmark with Docker Bench for Security

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
— host/runtime-level container security, distinct from the image-content scanning covered in the
`container-security/image-scanning-and-hardening` demo. Trivy scans what's **inside** an image; Docker
Bench audits **how a container is actually run** and how the Docker daemon itself is configured.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — baseline run

```bash
git clone https://github.com/docker/docker-bench-security.git /tmp/docker-bench-security
cd /tmp/docker-bench-security
sudo sh docker-bench-security.sh
```

Read the output — it's organized into sections (host configuration, daemon configuration, daemon files,
container images, container runtime, ...). Note which sections currently pass with no containers of
ours running.

## Task 2 — start the dangerous container and re-scan

```bash
docker compose -f start/docker-compose.yml up -d
sudo sh /tmp/docker-bench-security/docker-bench-security.sh
```

Confirm the **Container Runtime** section now flags: a privileged container, a container sharing the
host's PID namespace, and a container with a sensitive host path mounted in (the Docker socket).

**Write down, specifically, why mounting `/var/run/docker.sock` into a container is functionally
equivalent to giving that container root access to the entire host** — not just "a bad practice," the
actual mechanism. (Hint: what can anyone with access to that socket ask the Docker daemon to do, and
what does the Docker daemon itself run as?)

## Task 3 — build `complete/`: remove all three

Build `complete/docker-compose.yml` with `privileged` removed, `pid: host` removed, the Docker socket
mount removed, and explicit resource limits added (`mem_limit`, `cpus`) — resource limits aren't a
security fix on their own, but Docker Bench's container-runtime section checks for them too, for the
same "contain the blast radius of anything that goes wrong" reasoning as everything else in this
exercise.

```bash
docker compose -f start/docker-compose.yml down
docker compose -f complete/docker-compose.yml up -d
sudo sh /tmp/docker-bench-security/docker-bench-security.sh
```

Confirm the container-runtime findings from Task 2 are now clear.

## Task 4 — wire it into CI

Write `complete/.github/workflows/docker-bench.yml` running Docker Bench on a schedule (this checks the
runner's Docker daemon and running containers, not source code — it doesn't make sense as a per-PR gate
the way SAST does) and uploading the results as a build artifact.

## Acceptance criteria — you're done when:

- [ ] You have a baseline Docker Bench run with no dangerous containers present.
- [ ] Docker Bench flags all three problems (privileged, host PID, Docker socket mount) once
  `start/docker-compose.yml` is running.
- [ ] You can explain the exact mechanism by which a Docker-socket mount equals host root, not just that
  it's risky.
- [ ] Docker Bench's container-runtime findings clear against `complete/docker-compose.yml`.
- [ ] `complete/.github/workflows/docker-bench.yml` exists and runs on a schedule.
