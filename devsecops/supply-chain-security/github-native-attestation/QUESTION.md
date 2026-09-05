# Exercise — GitHub Native Artifact Attestations

**Covers:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) — provenance and attestation, this time using GitHub's own first-party mechanism instead of the [`supply-chain-security/sbom-and-artifact-signing`](../sbom-and-artifact-signing/) demo's Sigstore/cosign approach. This exercise also covers a case cosign's classic workflow doesn't center on: attesting a **plain file artifact** (a release tarball), not just a container image.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step. **Generating and verifying a real attestation requires pushing to an actual GitHub repository and running a real GitHub Actions workflow** — GitHub's attestation mechanism is issued by GitHub itself at run time, so there's no local-only equivalent the way `cosign`'s key-based signing had one. If you don't have a repo to push a throwaway workflow to, read `ANSWER.md` as a full worked walkthrough instead.

## Task 1 — build the release artifact

```bash
cd start && tar -czf release-cli.tar.gz release-cli.sh && cd ..
```

This is `start/`'s "before" state: a real artifact, with no way for anyone downloading it to verify it actually came from a specific, trusted build.

## Task 2 — attest a plain file artifact

Write `complete/.github/workflows/release.yml`:

```yaml
name: Release
on:
  push:
    tags: ["v*"]

permissions:
  contents: write
  id-token: write     # required for keyless attestation
  attestations: write # required to publish the attestation

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7

      - name: Build release artifact
        run: tar -czf release-cli.tar.gz release-cli.sh

      - name: Attest build provenance
        uses: actions/attest-build-provenance@<pin-to-a-real-commit-sha> # v1.x
        with:
          subject-path: "release-cli.tar.gz"

      - name: Upload release asset
        uses: softprops/action-gh-release@<pin-to-a-real-commit-sha>
        with:
          files: release-cli.tar.gz
```

Push a tag to trigger it (`git tag v0.1.0 && git push origin v0.1.0`), then, once the run completes:

```bash
gh attestation verify release-cli.tar.gz -o <your-github-org-or-username>
```

Confirm it reports the attestation as verified, naming this exact repository and workflow as the source.

## Task 3 — attest a container image, and note what's different

Extend `complete/.github/workflows/release.yml` to also build and push a container image to GHCR, then attest it using `subject-name`/`subject-digest` instead of `subject-path` (a container image is identified by its registry reference and digest, not a local file path).

```bash
gh attestation verify oci://ghcr.io/<your-org>/<your-repo>:<tag> -o <your-org>
```

## Task 4 — compare against cosign, honestly

You've now attested an artifact with both cosign/Sigstore (the `sbom-and-artifact-signing` demo) and GitHub's native mechanism. Write your own comparison: what does GitHub's native attestation give you that cosign doesn't, in a GitHub-only shop? What does cosign give you that GitHub's native mechanism structurally can't? Be specific about *portability* — think about what happens if this same organization also ships from GitLab or Bitbucket for a different product line.

## Acceptance criteria — you're done when:

- [ ] `complete/.github/workflows/release.yml` attests the plain-file release artifact using `actions/attest-build-provenance`, and — if you have a real repo to push to — you've verified it with `gh attestation verify`.
- [ ] The same workflow also attests a container image using `subject-digest`, and you understand why the subject reference shape differs from the file case.
- [ ] You have a specific, honest written comparison against cosign for Task 4, not a restatement of "they're similar."
