# Answer / Walkthrough — The Capstone: A Full Secure Pipeline Blueprint

Reference solution for `QUESTION.md`. Read this after attempting your own job graph and YAML first —
this exercise's entire value is in the design attempt, not in copying a finished file.

## The full job graph

```yaml
# complete/.github/workflows/pipeline.yml
name: Secure Pipeline

on:
  push:
    branches: [main]
  pull_request:

permissions: {}

jobs:
  secret-scan:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
        with: {fetch-depth: 0}
      - uses: gitleaks/gitleaks-action@ff98106e4c7b2bc287b24eaf42907196329070c # v2.3.6

  sast:
    needs: secret-scan
    runs-on: ubuntu-latest
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
      - run: pip install semgrep && semgrep scan --config=p/security-audit --error .

  sca:
    needs: secret-scan
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
      - run: pip install pip-audit && pip-audit -r requirements.txt

  iac-scan:
    needs: secret-scan
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
      - run: echo "tfsec/checkov would run here against any *.tf in this repo"

  build:
    needs: [sast, sca, iac-scan]
    runs-on: ubuntu-latest
    permissions:
      contents: read
      packages: write
    outputs:
      image: ${{ steps.meta.outputs.image }}
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
      - id: meta
        run: |
          IMAGE=ghcr.io/${{ github.repository }}/checkout-api:${{ github.sha }}
          echo "image=$IMAGE" >> "$GITHUB_OUTPUT"
      - run: docker build -t ${{ steps.meta.outputs.image }} .
      - run: docker push ${{ steps.meta.outputs.image }}

  image-scan:
    needs: build
    runs-on: ubuntu-latest
    permissions:
      contents: read
      security-events: write
    steps:
      - uses: aquasecurity/trivy-action@6c175e9c4083a92bbca2f9724c8a5e33bc2d97a5 # 0.28.0
        with:
          image-ref: ${{ needs.build.outputs.image }}
          severity: CRITICAL,HIGH
          ignore-unfixed: true
          exit-code: 1

  sbom:
    needs: image-scan
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: anchore/sbom-action@0.17.2
        with:
          image: ${{ needs.build.outputs.image }}
          format: cyclonedx-json
          output-file: sbom.json
      - uses: actions/upload-artifact@834a144ee995460fba8ed112a2fc961b36a5ec5 # v4.3.6
        with: {name: sbom, path: sbom.json}

  sign-and-attest:
    needs: sbom
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write   # required for keyless signing
      packages: write
    steps:
      - uses: sigstore/cosign-installer@59acb6260d9c0ba8f4a2f9d9b48431a222b68e20 # v3.6.0
      - uses: actions/download-artifact@fa0a91b85d4f404e444e00e005971372dc801d16 # v4.1.8
        with: {name: sbom}
      - run: cosign sign --yes ${{ needs.build.outputs.image }}
      - run: cosign attest --yes --predicate sbom.json --type cyclonedx ${{ needs.build.outputs.image }}

  dast:
    needs: sign-and-attest
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - name: Deploy to ephemeral preview environment
        run: echo "pretend-deploy ${{ needs.build.outputs.image }} to a disposable staging URL"
      - name: ZAP baseline scan against the preview
        run: |
          docker run -t zaproxy/zap-stable zap-baseline.py \
            -t ${{ vars.PREVIEW_URL }} -r zap-report.html

  policy-gate:
    needs: dast
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write
    steps:
      - uses: sigstore/cosign-installer@59acb6260d9c0ba8f4a2f9d9b48431a222b68e20 # v3.6.0
      - name: Verify signature before allowing deploy
        run: |
          cosign verify \
            --certificate-identity="https://github.com/${{ github.repository }}/.github/workflows/pipeline.yml@refs/heads/main" \
            --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
            ${{ needs.build.outputs.image }}
      - name: Verify SBOM attestation is present and valid
        run: |
          cosign verify-attestation --type cyclonedx \
            --certificate-identity="https://github.com/${{ github.repository }}/.github/workflows/pipeline.yml@refs/heads/main" \
            --certificate-oidc-issuer="https://token.actions.githubusercontent.com" \
            ${{ needs.build.outputs.image }}

  deploy:
    needs: policy-gate
    if: github.ref == 'refs/heads/main'
    runs-on: ubuntu-latest
    permissions:
      contents: read
      id-token: write   # OIDC to the cloud provider — no static deploy key
    steps:
      - name: Assume least-privilege deploy role via OIDC
        run: echo "aws sts assume-role-with-web-identity ... (per this course's IAM material)"
      - name: Deploy
        run: echo "real-deploy ${{ needs.build.outputs.image }} to production"
```

**On the illustrative SHAs:** every commit SHA above is a realistic-looking placeholder for this
exercise, matching the version noted in each comment — look up the real, current SHA for whatever tag
you intend to pin, directly from each action's own repository, rather than trusting a hardcoded value in
any document (including this one).

## Task 3 — the ordering, justified

1. **SAST/SCA/IaC-scan run in parallel, before the build, because none of them need a built artifact at
   all** — SAST reads source code, SCA reads a manifest file, IaC scanning reads config files. They have
   no dependency on each other's output or on anything the `build` job produces, so running them
   sequentially would only add wall-clock time for zero benefit. Running them **before** `build` is the
   "fail fast on cheap checks before paying for expensive ones" principle from the SAST/DAST/SCA
   material: these are the fastest checks in the whole pipeline (seconds to low minutes), so a real
   problem is caught and the pipeline stops before ever spending time building and pushing a container
   image for code that was going to be rejected anyway.
2. **Image scan runs only after `build`, never before, because there's nothing to scan yet** — Trivy
   scans a built image's actual OS/runtime layers; that object doesn't exist until the `build` job
   produces it. This is a hard, structural dependency, not a stylistic ordering choice.
3. **SBOM generation happens after the image scan, not before or in parallel, because the SBOM should
   describe exactly the artifact that's about to move forward in the pipeline** — generating it from the
   same built image the scan just evaluated (rather than, say, from source before build) means the SBOM
   and the scan results are guaranteed to describe the identical artifact, with no risk of drift between
   "what we scanned" and "what we documented."
4. **DAST must run after signing (and, practically, after a real deploy of that exact signed image to a
   preview environment), because DAST fundamentally needs something running to attack** — it's not
   testing source code or even a static image; it's sending real HTTP requests against a live instance.
   Signing first, then deploying the *signed* artifact to the preview environment DAST tests against,
   also means DAST is testing the exact same artifact that (if everything downstream passes) will reach
   production — not a separately-built, unsigned stand-in.
5. **The policy gate checks that the specific image about to be deployed has both a valid signature (it
   genuinely came from this pipeline, untampered) and a valid SBOM attestation (its contents are known
   and documented) — and it runs dead last, immediately before `deploy`, because it's the final
   trust checkpoint, not a scan.** Every earlier stage answers "is this code/artifact safe" one property
   at a time; the policy gate answers a different, final question: "is the *exact* artifact sitting in
   the registry right now, ready to deploy, the one that actually passed everything upstream" — moving it
   earlier would mean checking a signature that doesn't exist yet (signing hasn't happened) or checking
   against an artifact that could still be replaced by a later stage before deploy actually runs.

## The single most important takeaway from this whole exercise

**None of the individual commands in this file are new.** Every tool invocation was already covered,
explained, and practiced in an earlier demo in this series. What this capstone actually tests is whether
you can look at a real, multi-stage security pipeline and reason correctly about *dependency structure*:
what genuinely must happen before what, what can run in parallel with no loss of safety, and where a
gate belongs relative to what it's actually gating. That's the actual, transferable skill a real
DevSecOps role tests for — not memorizing flags.

## See also

The tutorial's own [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
chapter's "Putting It All Together" section is the original diagram this exercise implements as real YAML.
