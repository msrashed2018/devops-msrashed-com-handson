# Answer / Walkthrough — Continuous SBOM Monitoring with Dependency-Track

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1-2 — ingestion

Dependency-Track's own vulnerability database is populated from the National Vulnerability Database, the OSV database, and the GitHub Advisory Database, refreshed on an ongoing internal schedule — this is the entire mechanism behind Task 4's "immediate finding, no scan step" behavior later. `autoCreate=true` on the upload lets the API create a new project on first upload rather than requiring you to pre-create it through the UI first, which is exactly the shape a CI pipeline needs (a build shouldn't need a manual UI step before it can upload its own SBOM).

## Task 3 — the actual value proposition, made concrete

Finding the same `urllib3` vulnerability independently flagged on both `shipping-rates` and `invoice-generator`, then confirming Dependency-Track's own cross-project view surfaces both from a single finding, is the entire point of this exercise: **without a tool like this, the honest answer to "how long would it take two genuinely unrelated teams to discover they share the same vulnerable dependency" is measured in days, if it happens at all** — it requires someone in each team to independently notice a new CVE announcement, manually check their own dependency tree, and then someone across teams to realize the overlap even exists. With every SBOM already centrally ingested, the same question becomes a single lookup against data that's already there, answered in seconds. This is precisely the tutorial's own Log4Shell framing — "which of our applications actually use this library" — but demonstrated here with two real, independently-generated SBOMs rather than a hypothetical.

## Task 4 — the policy, and the "no scan step" behavior

A **Policy** in Dependency-Track is evaluated continuously against every component in every project it applies to, re-checked automatically whenever new vulnerability data arrives — not run on demand the way `pip-audit` or `trivy image` are. This is the specific distinction worth being precise about, since it's easy to conflate with ordinary SCA tooling: `pip-audit`/`trivy` answer "what's wrong with this artifact, right now, at the moment I invoke the tool." Dependency-Track answers "of everything I've ever ingested, what's wrong as of the current state of the vulnerability database" — a fundamentally different, standing question rather than a point-in-time one.

Re-uploading an SBOM with a newly bumped, historically-vulnerable version produces a finding the moment ingestion completes, with zero separate "click scan" step — because ingestion itself triggers matching against the already-current vulnerability database, exactly reproducing (at exercise scale) what happens automatically, for every stored SBOM, the moment a real new CVE is published in production use.

## Task 5 — CI wiring

```yaml
# complete/.github/workflows/upload-sbom.yml
name: Upload SBOM to Dependency-Track
on:
  push:
    branches: [main]

permissions:
  contents: read

jobs:
  upload-sbom:
    strategy:
      matrix:
        service: [shipping-rates, invoice-generator]
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7

      - name: Generate SBOM
        run: |
          pip install cyclonedx-bom
          cd ${{ matrix.service }}
          cyclonedx-py requirements -o sbom.json

      - name: Upload to Dependency-Track
        run: |
          curl -X POST "${{ vars.DTRACK_URL }}/api/v1/bom" \
            -H "X-Api-Key: ${{ secrets.DTRACK_API_KEY }}" \
            -F "autoCreate=true" \
            -F "projectName=${{ matrix.service }}" \
            -F "projectVersion=${{ github.sha }}" \
            -F "bom=@${{ matrix.service }}/sbom.json"
```

**Why a matrix job across both services, rather than two hand-written duplicate jobs:** this is the exact same shape a real organization's monorepo (or, more commonly, a shared reusable workflow across many repos) uses to onboard every service onto the same continuous-monitoring pipeline with one maintained definition — adding a third service later means adding one line to the matrix, not copy-pasting an entire job block and risking it drifting from the original.

## See also

The tutorial's own [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) chapter's "Continuous SBOM Monitoring with Dependency-Track" section covers this exact distinction from a point-in-time SBOM generation tool.
