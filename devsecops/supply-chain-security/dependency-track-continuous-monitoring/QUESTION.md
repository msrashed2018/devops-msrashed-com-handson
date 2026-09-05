# Exercise — Continuous SBOM Monitoring with Dependency-Track

**Covers:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) — specifically the distinction between generating an SBOM per build (the `supply-chain-security/sbom-and-artifact-signing` demo) and continuously monitoring every SBOM you've ever generated against vulnerability data that's still being published today.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## The scenario

`start/shipping-rates/requirements.txt` and `start/invoice-generator/requirements.txt` belong to two unrelated services owned by two different teams. Neither team knows the other pinned the exact same vulnerable `urllib3` version. Your job: stand up Dependency-Track, ingest both services' SBOMs as separate projects, and prove the actual point of this tool — a single new vulnerability lookup instantly tells you it affects both, with zero re-scanning of either codebase.

## Task 1 — stand up Dependency-Track and generate the SBOMs

```bash
docker compose -f init/docker-compose.yml up -d
# first boot takes a few minutes — poll until the API responds
curl -s http://localhost:8081/api/version
```

Open `http://localhost:8082`, log in with the default `admin`/`admin` (you'll be forced to change it), and generate an API key under **Administration → Access Management → Teams**.

```bash
pip install cyclonedx-bom
cd start/shipping-rates && cyclonedx-py requirements -o sbom.json && cd ../..
cd start/invoice-generator && cyclonedx-py requirements -o sbom.json && cd ../..
```

## Task 2 — ingest both SBOMs as separate projects

```bash
export DTRACK_API_KEY=<your-generated-key>

curl -X POST "http://localhost:8081/api/v1/bom" \
  -H "X-Api-Key: $DTRACK_API_KEY" \
  -F "autoCreate=true" \
  -F "projectName=shipping-rates" \
  -F "projectVersion=1.0.0" \
  -F "bom=@start/shipping-rates/sbom.json"

curl -X POST "http://localhost:8081/api/v1/bom" \
  -H "X-Api-Key: $DTRACK_API_KEY" \
  -F "autoCreate=true" \
  -F "projectName=invoice-generator" \
  -F "projectVersion=1.0.0" \
  -F "bom=@start/invoice-generator/sbom.json"
```

Wait a minute or two (Dependency-Track processes each BOM asynchronously against its internal vulnerability database, itself continuously synced from NVD/OSV/GitHub Advisories), then open each project in the UI. Confirm both independently show a vulnerability against `urllib3` — you never told Dependency-Track these two projects were related in any way.

## Task 3 — prove the actual "instant search" value proposition

In the UI, navigate to the specific `urllib3` vulnerability finding on either project, then find its **Affected Projects** (or equivalent cross-project) view. Confirm it lists **both** `shipping-rates` and `invoice-generator` — a single vulnerability lookup, not two separate manual audits. Write down, specifically, how long this would have taken two unrelated teams to figure out on their own on the day a real, severe CVE against a shared library was announced, without a tool like this in place.

## Task 4 — define a policy, and simulate "a new CVE just dropped"

Define a **Policy** (Administration → Policy Management) that violates on any component with a **Critical** severity vulnerability, applied globally. Confirm both projects now show a policy violation.

Since you can't wait for a genuinely new CVE to be published for this exercise, simulate the real workflow instead: pick a *different*, currently-unaffected package version in one of the two `requirements.txt` files, bump it to a version with a known historical CVE, regenerate that project's SBOM, and re-upload it. Confirm Dependency-Track flags the new finding **immediately upon ingestion** — no separate "run a scan" step was needed, because the match happens against Dependency-Track's own continuously-updated vulnerability database, not a point-in-time tool invocation.

## Task 5 — wire it into CI

Write `complete/.github/workflows/upload-sbom.yml` generating an SBOM and uploading it to Dependency-Track after every build, for both services, using a `DTRACK_API_KEY` stored as a repository secret.

## Acceptance criteria — you're done when:

- [ ] Both projects are ingested into Dependency-Track as separate projects and both independently show the shared `urllib3` finding.
- [ ] You've found the cross-project "affected projects" view for that one finding and confirmed it lists both projects from a single lookup.
- [ ] A global policy exists and both projects show a violation against it.
- [ ] Re-uploading an SBOM with a newly-introduced known-vulnerable version produces an immediate finding, with no separate scan step.
- [ ] `complete/.github/workflows/upload-sbom.yml` exists and uploads an SBOM for each service after every build.
