# Supply chain security examples

Companion code for [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`sbom-and-artifact-signing`](sbom-and-artifact-signing/) | Syft SBOM generation, cosign key-based and keyless (OIDC) signing, and what a signature actually certifies |
| [`dependency-track-continuous-monitoring`](dependency-track-continuous-monitoring/) | Continuous SBOM monitoring across two unrelated services sharing a vulnerable dependency — the instant cross-project lookup a point-in-time scan can't give you |
| [`github-native-attestation`](github-native-attestation/) | GitHub's own `actions/attest-build-provenance` for a plain file and a container image, compared honestly against cosign/Sigstore's cross-platform portability |

Every example is independently runnable — see its own README for exact prerequisites and commands.
