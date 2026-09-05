# Answer / Walkthrough — SBOM Generation & Artifact Signing

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — reading the SBOM

Expect entries for `python:3.12-slim`'s own OS packages (`libc`, `openssl`, `zlib`, dozens more) plus
every Python package `flask` transitively pulls in (`werkzeug`, `click`, `jinja2`, `itsdangerous`,
`blinker`, `markupsafe`) — most people writing `requirements.txt = flask==3.0.3` never consciously chose
any of the transitively-pulled ones, which is exactly the SCA demo's transitive-dependency point applied
to a *built artifact* rather than a source-level requirements file: the SBOM captures the full, real
picture regardless of which layer introduced each component. If a severe CVE were announced tomorrow in
any single one of these — `jinja2`, `openssl`, anything — `grep`-ing this one SBOM file answers "are we
affected?" in seconds. The full value only compounds at scale: an org with hundreds of artifacts, each
with a stored SBOM, turns that same question into one search across all of them (exactly the
Dependency-Track pattern from the tutorial), instead of hundreds of separate manual audits.

## Task 2-3 — signing and attesting mechanics

```bash
cosign generate-key-pair
# Enter password for private key: ...
# cosign.key
# cosign.pub

cosign sign --key cosign.key invoice-generator:1.0.0
cosign verify --key cosign.pub invoice-generator:1.0.0
```

`cosign sign` computes the image's content digest, signs it with the private key, and pushes the
resulting signature as a separate OCI artifact alongside the image in the registry (or, for a purely
local image with no registry push, stores it as local signature metadata). `cosign verify` recomputes the
digest of whatever image is actually present right now and checks the signature against it using the
public key — verification is fundamentally a digest check, not a name/tag check, which is exactly what
Task 4 makes concrete.

```bash
cosign attest --key cosign.key --predicate invoice-generator-sbom.json --type cyclonedx invoice-generator:1.0.0
cosign verify-attestation --key cosign.pub --type cyclonedx invoice-generator:1.0.0
```

This is the in-toto attestation shape from the tutorial: the SBOM (a CycloneDX-typed `predicate`) is
wrapped in a signed envelope naming the image's digest as its `subject` — the same underlying mechanism
`cosign attest --type slsaprovenance` would use for a provenance statement instead, just with different
predicate content.

## Task 4 — what a signature actually certifies

After retagging `alpine:3.20` as `invoice-generator:1.0.0`, `cosign verify` fails — the tag now points at
a completely different image with a completely different content digest, and the stored signature was
issued for the *original* digest specifically, not for the string `invoice-generator:1.0.0`. This is the
core mechanism, worth stating precisely: **a signature certifies "this exact sequence of bytes, identified
by its cryptographic digest, was produced by whoever holds this key" — it says nothing about names or
tags at all**, which is exactly why the swap is detected regardless of the tag matching perfectly.

Rebuilding the identical source and re-checking against the original signature also fails, for the same
underlying reason: a Docker build produces a new image digest essentially every time (layer timestamps,
non-deterministic build metadata), even from byte-identical source files. **A signature is tied to one
specific build's output, not to "the source code that produced it" in the abstract** — this is precisely
why supply-chain provenance (the tutorial's Provenance section) is a *separate*, complementary concept
from signing: signing proves an artifact wasn't tampered with after a specific build; provenance records
*which* build, from *which* source, produced it in the first place.

## Task 5 — keyless signing

```yaml
# complete/.github/workflows/sign-and-attest.yml
name: Sign and Attest
on:
  push:
    branches: [main]

permissions:
  contents: read
  id-token: write
  packages: write

jobs:
  build-sign-attest:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Log in to GitHub Container Registry
        uses: docker/login-action@v3
        with:
          registry: ghcr.io
          username: ${{ github.actor }}
          password: ${{ secrets.GITHUB_TOKEN }}

      - name: Build and push image
        run: |
          docker build -t ghcr.io/${{ github.repository }}/invoice-generator:${{ github.sha }} .
          docker push ghcr.io/${{ github.repository }}/invoice-generator:${{ github.sha }}

      - name: Install Syft and cosign
        uses: anchore/sbom-action/download-syft@v0.17.2
      - uses: sigstore/cosign-installer@v3.6.0

      - name: Generate SBOM
        run: syft ghcr.io/${{ github.repository }}/invoice-generator:${{ github.sha }} -o cyclonedx-json > sbom.json

      - name: Sign image (keyless)
        run: cosign sign --yes ghcr.io/${{ github.repository }}/invoice-generator:${{ github.sha }}

      - name: Attest SBOM (keyless)
        run: cosign attest --yes --predicate sbom.json --type cyclonedx ghcr.io/${{ github.repository }}/invoice-generator:${{ github.sha }}
```

**Why `id-token: write` is the load-bearing line:** this permission is what lets the job request a
GitHub Actions-issued OIDC token identifying exactly this workflow, this repository, and this specific
run. `cosign sign --yes` (non-interactive) exchanges that token with Sigstore's Fulcio for a short-lived
(roughly 10-minute) signing certificate, signs with a key that only ever exists in memory for that one
operation, and records the event in Rekor's public transparency log — **no private key is generated,
stored, or managed by anyone, at any point**, which is the entire point relative to Task 2's manual key
pair: that `cosign.key` file is itself a secret someone now has to protect, rotate, and worry about
leaking — exactly the Part 4 secrets-management problem, recreated for signing specifically.

```bash
cosign verify \
  --certificate-identity="https://github.com/<your-org>/<your-repo>/.github/workflows/sign-and-attest.yml@refs/heads/main" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
  ghcr.io/<your-org>/<your-repo>/invoice-generator:<sha>
```

**Note the shape of verification changes too, not just the signing side:** you're no longer checking
"was this signed by the holder of this specific key file" — you're checking "was this signed by exactly
this workflow, in exactly this repository, on exactly this branch." A workflow running on a different
branch, or in a different repository entirely (even one that legitimately obtained a validly-signed OIDC
token from GitHub), fails this specific identity check — this is Sigstore's identity-bound verification
model, directly analogous to the `bound_claims` restriction on Vault's JWT/OIDC auth method from the
secrets-management material.

## See also

[syft cheat sheet](https://craftops.msrashed.com/cheatsheets/syft) and
[cosign cheat sheet](https://craftops.msrashed.com/cheatsheets/cosign) for full CLI references.
