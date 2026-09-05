# Exercise — SBOM Generation & Artifact Signing

**Covers:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
— SBOMs, artifact signing, and keyless signing specifically. This is the exact trust gap
**SolarWinds** exploited: a downstream consumer trusting an artifact just because it's in the right
registry with the right name/tag, with no way to verify it genuinely came from a trusted build process.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — build the image and generate an SBOM

```bash
docker build -t invoice-generator:1.0.0 -f start/Dockerfile start/
syft invoice-generator:1.0.0 -o cyclonedx-json > invoice-generator-sbom.json
```

Open the generated SBOM and confirm it lists every OS package and Python dependency inside the image —
not just `flask`, but everything `flask` itself depends on, and everything in the base image. Pick one
entry you didn't expect to see and `grep` for it directly:

```bash
grep -i "<something-you-found>" invoice-generator-sbom.json
```

Write down, in your own words, how this connects to the "instant search across every stored SBOM" value
proposition from the SCA material — an SBOM answers "what's in THIS artifact," and a CVE announcement
turns that into an instant, precise search instead of a manual audit.

## Task 2 — sign the image with a local key pair (understand the mechanics first)

```bash
cosign generate-key-pair
# creates cosign.key (private) and cosign.pub (public) — for THIS exercise
# only, never for a real production signing key, see Task 5

cosign sign --key cosign.key invoice-generator:1.0.0
cosign verify --key cosign.pub invoice-generator:1.0.0
```

Confirm verification succeeds and prints the signature details.

## Task 3 — attach the SBOM as a signed attestation

```bash
cosign attest --key cosign.key --predicate invoice-generator-sbom.json --type cyclonedx invoice-generator:1.0.0
cosign verify-attestation --key cosign.pub --type cyclonedx invoice-generator:1.0.0
```

## Task 4 — prove what signing actually protects against

Simulate a supply-chain substitution: retag a **different** image under the same name/tag your signature
was issued for, as if an attacker had swapped it after the fact.

```bash
docker pull alpine:3.20
docker tag alpine:3.20 invoice-generator:1.0.0
cosign verify --key cosign.pub invoice-generator:1.0.0
```

Confirm verification now **fails**. Rebuild the real image (`docker build -t invoice-generator:1.0.0 ...`
again) to restore it, and confirm verification against the *original* signature also now fails, since a
rebuild — even from identical source — produces a different image digest. Write down what this tells you
about what a signature actually certifies (hint: it's not "this name/tag is legitimate").

## Task 5 — build `complete/`: keyless signing via GitHub Actions OIDC

The key pair from Task 2 is itself a long-lived secret you now have to store and protect — exactly the
Part 4 secrets-management problem, applied to signing. Write
`complete/.github/workflows/sign-and-attest.yml` using **keyless** signing instead: no stored private
key at all, using the workflow's own GitHub Actions OIDC token as proof of identity (Sigstore's Fulcio
issues a short-lived certificate, Rekor logs the signing event publicly).

```yaml
permissions:
  contents: read
  id-token: write   # required for keyless OIDC signing
  packages: write
```

Include steps to: build the image, generate the SBOM with Syft, sign the image keylessly with
`cosign sign`, and attach the SBOM as a keyless attestation with `cosign attest`.

**This step can only be fully verified by actually pushing to a real GitHub repository and letting the
workflow run** — a GitHub Actions OIDC token is only genuinely issued inside a real GitHub Actions run,
not locally. If you have a throwaway public repo to push this to, do it, then verify the real result:

```bash
cosign verify \
  --certificate-identity="https://github.com/<your-org>/<your-repo>/.github/workflows/sign-and-attest.yml@refs/heads/main" \
  --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
  <your-registry>/invoice-generator:<tag>
```

## Acceptance criteria — you're done when:

- [ ] You've generated an SBOM, found something unexpected in it, and connected it to the "instant
  search" argument from the SCA demo.
- [ ] `cosign verify --key cosign.pub` succeeds against the correctly signed original image.
- [ ] `cosign verify-attestation` succeeds for the SBOM attestation.
- [ ] You've proven verification fails against a swapped image AND against a rebuild of the identical
  source, and can explain what a signature actually certifies as a result.
- [ ] `complete/.github/workflows/sign-and-attest.yml` exists, uses keyless signing (`id-token: write`,
  no stored private key), and — if you have somewhere to push it — you've verified a real result.
