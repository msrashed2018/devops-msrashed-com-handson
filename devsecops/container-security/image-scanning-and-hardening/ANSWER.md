# Answer / Walkthrough — Container Image Scanning & Dockerfile Hardening

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — insecure image scan

`ubuntu:latest` typically carries dozens to low-hundreds of HIGH/CRITICAL findings at any given time —
not because Ubuntu is poorly maintained, but because a full general-purpose OS image ships hundreds of
packages this app never uses at runtime (a compiler toolchain, networking utilities, shell utilities),
each one a potential CVE surface this specific app gains zero benefit from carrying. `--exit-code 1`
returning non-zero against `--severity CRITICAL` is exactly what a CI step checks (`if [ $? -ne 0 ]`, or
just letting the non-zero exit naturally fail the job step).

## Task 2 — root user and the baked-in secret

`docker run --rm order-worker:insecure whoami` prints `root` because `start/Dockerfile` never declares a
`USER` instruction at all — Docker's default is root unless a Dockerfile explicitly opts out of it.

`docker history --no-trunc` shows the `ENV AWS_SECRET_ACCESS_KEY=...` instruction as a permanent, visible
layer — **this is true even if a later instruction did `ENV AWS_SECRET_ACCESS_KEY=` (empty) or
`unset`-style tricks in a `RUN` command**, because each Dockerfile instruction creates its own immutable
layer; a later layer can hide a value from the *final running container's environment*, but the earlier
layer — and the secret inside it — is still fully present in the image and extractable by anyone who can
pull it (`docker save` + inspect the layer tarballs, or simply `docker history`). **This matters even for
an image that's "never pushed to a public registry"** because: (1) it's very likely still pushed to *some*
registry — a private one, with its own access surface and its own potential misconfiguration risk; (2)
anyone with `docker pull` access to that registry — a broader set of people than "who can read the
source code," often including CI systems, other teams, contractors — now also has the secret; and (3) the
image is functionally a second copy of your secret with its own, separate lifecycle from your source
repo's own secret-rotation practices, which is exactly the kind of secret sprawl the tutorial's secrets
management material warns about.

## Task 3 — the hardened Dockerfile

```dockerfile
# complete/Dockerfile
FROM python:3.12.5-slim AS builder

WORKDIR /app
COPY requirements.txt .
RUN pip install --no-cache-dir --user -r requirements.txt

FROM python:3.12.5-slim
WORKDIR /app

# Copy only the installed packages, not pip/build tooling itself
COPY --from=builder /root/.local /root/.local
COPY app.py .

RUN useradd --create-home --uid 1000 appuser
USER appuser
ENV PATH=/root/.local/bin:$PATH

# No ENV secrets here — AWS_SECRET_ACCESS_KEY is injected at container
# RUNTIME (docker run -e AWS_SECRET_ACCESS_KEY=... or, in production, a
# workload-identity mechanism per the secrets management material — never
# baked into the image at build time).

CMD ["python", "app.py"]
```

```bash
docker build -t order-worker:hardened -f complete/Dockerfile complete/
docker run --rm order-worker:hardened whoami
# appuser

trivy image --exit-code 1 --severity CRITICAL --ignore-unfixed order-worker:hardened
echo "exit code: $?"
# 0
```

**Why `--ignore-unfixed` is included even on the hardened image:** even a minimal, actively-maintained
`slim` base can carry a handful of findings with no available patch yet — failing a build on a CVE that
literally cannot be fixed right now blocks all progress for zero actionable benefit. This isn't
loosening the gate for convenience — it's the same real, defensible tuning decision named in the
tutorial's Trivy section, applied here.

**Image size:** `docker images` will typically show the insecure `ubuntu:latest`-based image in the
several-hundred-MB range, versus the hardened `python:3.12-slim` multi-stage image at a fraction of that
size — the difference is almost entirely the OS packages and pip's own build cache that never needed to
exist in the final image at all. A smaller image isn't just an operational nicety (faster pulls, less
registry storage cost) — it's a materially smaller attack surface: fewer binaries an attacker could pivot
to if they ever did get code execution inside the container.

## Task 4 — SBOM and CI

```bash
trivy image --format cyclonedx --output complete/sbom.json order-worker:hardened
```

```yaml
# complete/.github/workflows/image-scan.yml
name: Container Image Scan
on: [push, pull_request]

permissions:
  contents: read
  security-events: write

jobs:
  trivy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build image
        run: docker build -t order-worker:${{ github.sha }} -f Dockerfile .

      - name: Scan with Trivy
        uses: aquasecurity/trivy-action@0.28.0
        with:
          image-ref: order-worker:${{ github.sha }}
          format: sarif
          output: trivy-results.sarif
          severity: CRITICAL,HIGH
          ignore-unfixed: true
          exit-code: 1

      - name: Upload SARIF to GitHub Code Scanning
        uses: github/codeql-action/upload-sarif@v3
        if: always()
        with:
          sarif_file: trivy-results.sarif
```

**Why `aquasecurity/trivy-action@0.28.0` (an exact tag), not `@master` or a bare `@v0`:** this is the
exact same third-party-action supply-chain risk covered for `actions/checkout` and the real 2024
`tj-actions/changed-files` compromise elsewhere in this course — a mutable reference means your pipeline
trusts whatever code that reference points to *whenever it's checked out*, not the code you actually
reviewed. Pin every third-party action the same way, not just the ones scanning for security issues
specifically — the scanning action itself is just as much a supply-chain dependency as anything it scans.

## See also

[trivy cheat sheet](https://craftops.msrashed.com/cheatsheets/trivy) for the full CLI reference.
