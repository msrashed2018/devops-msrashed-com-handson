# Answer / Walkthrough — GitHub Native Artifact Attestations

Reference solution for `QUESTION.md`. Read this after attempting each task yourself, or as a full worked walkthrough if you have no repo to push a real workflow to.

## Task 2 — the plain-file attestation

`actions/attest-build-provenance` is built on the same underlying mechanism as cosign's keyless signing — a Sigstore-issued, short-lived certificate tied to the workflow's own GitHub Actions OIDC identity, with the attestation itself following the in-toto/SLSA provenance shape covered in the tutorial — but wraps it as a single first-party GitHub Action with no separate `cosign` CLI install required, and stores the resulting attestation in GitHub's own attestation store (queryable via the `gh attestation` CLI and GitHub's API) rather than requiring you to separately manage where a cosign signature lives.

`gh attestation verify release-cli.tar.gz -o <org>` recomputes the local file's digest and checks GitHub's attestation store for a matching, validly-signed provenance statement naming this exact repository — a downstream consumer never needs to trust the file just because it's sitting on the right Releases page; they can verify it came from your real build process with one command.

## Task 3 — the container-image case

```yaml
      - name: Build and push image
        run: |
          docker build -t ghcr.io/${{ github.repository }}:${{ github.ref_name }} .
          docker push ghcr.io/${{ github.repository }}:${{ github.ref_name }}

      - name: Get image digest
        id: digest
        run: |
          DIGEST=$(docker inspect --format='{{index .RepoDigests 0}}' ghcr.io/${{ github.repository }}:${{ github.ref_name }} | cut -d'@' -f2)
          echo "digest=$DIGEST" >> "$GITHUB_OUTPUT"

      - name: Attest container image
        uses: actions/attest-build-provenance@<pin-to-a-real-commit-sha> # v1.x
        with:
          subject-name: ghcr.io/${{ github.repository }}
          subject-digest: ${{ steps.digest.outputs.digest }}
```

**Why a container image is identified by `subject-name` + `subject-digest`, not `subject-path`:** a container image doesn't exist as a single local file the runner can point at — it's a registry reference resolving to a content-addressed digest, potentially multi-platform (several digests under one tag). Attesting the exact digest (not the mutable tag) is the same principle as pinning a third-party GitHub Action by commit SHA rather than a tag, covered in the `cicd-pipeline-security/github-actions-hardening` demo — the attestation must bind to something that can't be silently moved out from under it later.

## Task 4 — GitHub native vs. cosign, honestly

**What GitHub's native attestation gives you in a GitHub-only shop:** zero additional tooling to install for verification beyond the `gh` CLI most GitHub users already have, attestations visible directly in GitHub's own UI (a "Verified" indicator on releases/packages), and — at the Enterprise tier — org-wide **artifact attestation policies** that can be centrally enforced (e.g., "no image may be pulled into this organization's registry unless it carries a valid attestation from an approved repository"), all without needing to stand up or configure any separate infrastructure.

**What cosign/Sigstore gives you that GitHub's native mechanism structurally can't:** portability across CI platforms and registries. Cosign's keyless signing (the `sbom-and-artifact-signing` demo) works identically whether the workflow runs on GitHub Actions, GitLab CI, or Bitbucket Pipelines — each platform's own OIDC token is exchanged with the same Sigstore Fulcio/Rekor infrastructure, and `cosign verify` doesn't care which CI platform produced the signature. GitHub's native attestation is, by design, GitHub-specific — verifying it depends on GitHub's own attestation store and API. **The concrete scenario this matters for, directly from Task 4's own prompt:** an organization shipping one product line from GitHub Actions and another from GitLab CI (a real, common shape for a company that's grown by acquisition, or that migrated only part of its estate) needs a single, consistent verification story across both — cosign provides that; GitHub's native mechanism, used alone, would mean two separate verification paths for two halves of the same organization's supply chain.

**A defensible senior-level answer:** default to GitHub's native attestation for a GitHub-only organization that wants the lowest-friction path with first-party UI/policy integration; reach for cosign/Sigstore specifically when supply-chain verification needs to be consistent across more than one CI platform or registry — and note that the two aren't mutually exclusive, since GitHub's own mechanism is itself built on the same Sigstore infrastructure cosign uses.

## See also

[cosign cheat sheet](https://craftops.msrashed.com/cheatsheets/cosign) for the portable/cross-platform side of this comparison, and the [`supply-chain-security/sbom-and-artifact-signing`](../sbom-and-artifact-signing/) demo for cosign's own keyless signing walkthrough.
