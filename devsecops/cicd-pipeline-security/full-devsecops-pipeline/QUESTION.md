# Exercise — The Capstone: A Full Secure Pipeline Blueprint

**Covers:** everything in this series, combined. This is the tutorial's own "Secure Pipeline Blueprint"
— [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain) —
made real, as one actual, runnable GitHub Actions workflow.

Do this yourself. Don't open `ANSWER.md` until you've made a real attempt at the full job graph. This
is the biggest single exercise in the series — it's meant to feel like synthesis, not new material. Every
individual command below was already covered in an earlier demo; the actual skill being tested here is
**orchestration**: job ordering, dependencies, artifact passing, and where to place each gate.

## The scenario

`start/.github/workflows/pipeline.yml` is "bolt-on security" — build, then deploy, with **zero**
automated checks anywhere in between. Your job is to replace it with a fully layered pipeline
implementing every stage from this course, in the correct order, with the correct job dependencies.

## Task 1 — design the job graph on paper first

Before writing any YAML, sketch (on paper, or in a scratch file) the job graph you're about to build.
Answer these questions explicitly, and be ready to justify each:

1. Which checks can run **in parallel**, and which must run **sequentially**? (Hint: several of this
   course's checks don't depend on each other's output at all.)
2. Which checks are **cheap and fast**, and should run first so a failure is caught before paying for
   anything expensive? Which are **slow/expensive**, and should only run after the cheap checks pass?
3. Where does the container image actually get **built** relative to the checks that scan source code
   vs. the checks that scan the built image?
4. Where does **DAST** have to sit, given it needs something actually running to attack?
5. Where does the **policy gate** sit relative to signing — what exactly is it verifying?

## Task 2 — build `complete/.github/workflows/pipeline.yml`

Implement the following stages as separate jobs with correct `needs:` dependencies, reusing the exact
tools and commands from each named demo:

1. **Secret scan** (gitleaks) — on every push, first, standalone.
2. **SAST** (Semgrep) — parallel with SCA and IaC scan.
3. **SCA** (pip-audit) — parallel with SAST and IaC scan.
4. **IaC scan** (tfsec/Checkov, if this repo had Terraform — for this exercise, simulate it as its own
   job even with a placeholder step) — parallel with SAST and SCA.
5. **Build** the container image — `needs: [sast, sca, iac-scan]`.
6. **Image scan** (Trivy) — `needs: build`.
7. **SBOM generation** (Syft) — `needs: image-scan`.
8. **Sign + attest** (cosign, keyless) — `needs: sbom`.
9. **DAST** (ZAP baseline against an ephemeral preview deployment) — `needs: sign-and-attest`.
10. **Policy gate** — verify the image's signature AND its SBOM attestation are both present and valid
    before allowing deploy — `needs: dast`.
11. **Deploy** — `needs: policy-gate`, using least-privilege OIDC credentials, not a static cloud key.

Apply every lesson from the `cicd-pipeline-security/github-actions-hardening` demo throughout: an
explicit minimal `permissions:` block per job, every third-party action pinned to a commit SHA, the
correct trigger for any step touching untrusted code.

## Task 3 — justify the ordering, in writing

Answer, specifically, referencing your actual job graph:

1. Why do SAST/SCA/(simulated) IaC scan run in parallel rather than sequentially, and why do they all
   run **before** the image is even built?
2. Why does the image scan run only **after** the build, never before?
3. Why does SBOM generation happen after the image scan, not before or in parallel with it?
4. Why must DAST run **after** signing, given DAST is testing a live, running instance rather than the
   built artifact directly?
5. What specifically does the policy gate check, and why is it the very last automated step before
   deploy rather than, say, running earlier alongside the other scans?

## Acceptance criteria — you're done when:

- [ ] You have a written job-graph sketch from Task 1, done **before** writing YAML.
- [ ] `complete/.github/workflows/pipeline.yml` implements all 11 stages with correct `needs:`
  relationships (parallel where nothing depends on shared output, sequential where it genuinely does).
- [ ] Every job has an explicit, minimal `permissions:` block.
- [ ] Every third-party action reference is pinned to a commit SHA with a version comment.
- [ ] You have written, specific answers to all five of Task 3's ordering questions — not generic
  restatements of "security is important," but reasoning tied to your actual job graph.
