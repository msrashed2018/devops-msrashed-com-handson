# Exercise — Container Image Scanning & Dockerfile Hardening

**Covers:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)
— image scanning with Trivy, and Dockerfile hardening.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Why this matters (real incidents, not a theoretical exercise)

- **CVE-2019-5736**: a malicious container running **as root** could overwrite the host's `runc` binary,
  achieving code execution on the *host* — not just inside the container. Running as non-root is a
  direct, concrete mitigation: the exploit required write access `runc`'s process would only have as
  root.
- **Tesla's 2018 cryptojacking incident**: attackers found an exposed, unauthenticated Kubernetes
  dashboard and deployed cryptomining containers running with more privilege than they needed, inside
  Tesla's own cloud infrastructure — a real, public example of exactly the "container escape blast
  radius" and "least privilege" concerns this chapter covers.

`start/Dockerfile` contains real mistakes matching both of these risk categories, plus a floating base
image and a baked-in credential.

## Task 1 — build the insecure image and scan it

```bash
docker build -t order-worker:insecure -f start/Dockerfile start/
trivy image order-worker:insecure
trivy image --severity HIGH,CRITICAL order-worker:insecure
```

Read the actual findings — expect a substantial number of HIGH/CRITICAL OS-package vulnerabilities, since
`ubuntu:latest` is a full, general-purpose OS image with hundreds of packages, none of which this app
actually needs at runtime.

```bash
trivy image --exit-code 1 --severity CRITICAL order-worker:insecure; echo "exit code: $?"
```

Confirm this returns a non-zero exit code — this is exactly the mechanism a CI job would use to block a
merge.

## Task 2 — confirm the root-user and baked-secret problems directly

```bash
docker run --rm order-worker:insecure whoami
```

Confirm it prints `root`. Then:

```bash
docker history order-worker:insecure --no-trunc | grep -i AWS_SECRET
```

Confirm the "hardcoded" credential (a safe, publicly-documented AWS example key — see the comment in
`start/Dockerfile`) is visible directly in the image's layer history — **this is true even if a later
Dockerfile instruction tried to unset or overwrite the variable**, since each layer is permanent. Write
down, in your own words, why this matters even for an image that's never pushed to a public registry.

## Task 3 — build `complete/`: a hardened Dockerfile

Build `complete/Dockerfile` with:

1. A **pinned, minimal base image** (a specific `python:3.12.x-slim` tag, not `ubuntu:latest`).
2. A **multi-stage build** — the final stage shouldn't carry `pip`, build tools, or anything only needed
   to *install* dependencies.
3. A **non-root `USER`**.
4. **No secrets baked in anywhere** — `AWS_SECRET_ACCESS_KEY` should be read from the environment at
   container **runtime** (`docker run -e ...`), never set in the Dockerfile.
5. Confirm:

```bash
docker build -t order-worker:hardened -f complete/Dockerfile complete/
docker run --rm order-worker:hardened whoami   # must NOT be root
trivy image --exit-code 1 --severity CRITICAL --ignore-unfixed order-worker:hardened; echo "exit code: $?"
```

Compare `docker images` output for `order-worker:insecure` vs `order-worker:hardened` — write down the
size difference and why it exists.

## Task 4 — generate an SBOM and wire up CI

```bash
trivy image --format cyclonedx --output complete/sbom.json order-worker:hardened
```

Write `complete/.github/workflows/image-scan.yml` that builds the image, runs Trivy with
`--exit-code 1 --severity CRITICAL,HIGH --ignore-unfixed`, and uploads results as SARIF to GitHub Code
Scanning (`security-events: write` permission required) using `aquasecurity/trivy-action`, **pinned to
an exact release tag**, not a moving branch reference — tie this back to the third-party-action pinning
lesson from the CI/CD & Supply Chain Security material.

## Acceptance criteria — you're done when:

- [ ] `trivy image order-worker:insecure` reports HIGH/CRITICAL findings.
- [ ] You've confirmed `whoami` returns `root` inside the insecure image.
- [ ] You've confirmed the baked-in credential is visible via `docker history`, and can explain why that
  persists regardless of later Dockerfile instructions.
- [ ] `docker run --rm order-worker:hardened whoami` does **not** print `root`.
- [ ] `trivy image --exit-code 1 --severity CRITICAL --ignore-unfixed order-worker:hardened` exits 0.
- [ ] You can state the size difference between the two images and explain its cause.
- [ ] `complete/.github/workflows/image-scan.yml` exists, gates on CRITICAL/HIGH, and pins the Trivy
  action to an exact tag.
