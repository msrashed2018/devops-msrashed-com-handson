# Answer / Walkthrough — GitHub Actions Pipeline Hardening

Reference solution for `QUESTION.md`. Read this after attempting each task yourself.

## Task 1 — the four problems

1. **`on: pull_request_target` while checking out the PR's own head ref
   (`ref: ${{ github.event.pull_request.head.sha }}`) and then running that untrusted code
   (`npm install && npm test`).** `pull_request_target` runs with access to the **target repository's
   secrets**, even when triggered by a pull request from a completely untrusted fork — combined with
   explicitly checking out and executing the fork's own code, an attacker can open a PR whose `npm test`
   script (or a `postinstall` hook in a malicious dependency) simply prints every secret available to the
   job, or exfiltrates them to an external server. This is the **"pwn request"** pattern, named
   explicitly in this course's CI/CD & Supply Chain Security material as one of the most damaging,
   most common real GitHub Actions misconfigurations.
2. **`uses: some-org/changed-files-action@v3`** — a mutable tag reference. If that action's maintainer
   account is ever compromised (or the maintainer is coerced/bribed), an attacker can push malicious code
   under the *existing* `v3` tag, and every pipeline referencing `@v3` starts executing it on its very
   next run, with zero change on the consuming side. This is exactly the real 2024 `tj-actions/changed-files`
   compromise named in this course's material — a popular action's tag was compromised, and pipelines
   using the mutable reference (rather than a pinned commit SHA) unknowingly ran malicious code and leaked
   secrets.
3. **`curl -s https://coverage-vendor.example.com/install.sh | bash`** — fetching and immediately
   executing a remote script with no version pinning, no checksum, no signature verification. This is
   functionally identical to the real 2021 Codecov Bash Uploader incident named in this course's
   material: attackers modified a widely-used CI script fetched via exactly this pattern, and it
   exfiltrated CI environment secrets across thousands of pipelines that trusted it blindly.
4. **No `permissions:` block at all.** Without an explicit block, the job inherits the repository's
   default `GITHUB_TOKEN` permissions — commonly broad read/write access across many scopes (contents,
   packages, issues, pull requests) that this specific build-and-test job has no legitimate need for at
   all. Combined with problem #1, an attacker running code inside this job doesn't just have secrets —
   they potentially have a `GITHUB_TOKEN` capable of writing to the repository itself.

## Task 2 — the fix

```yaml
# complete/.github/workflows/build.yml
name: Build and Test

on: pull_request   # not pull_request_target — this trigger has NO access
                    # to the target repository's secrets at all, which is
                    # exactly the correct, safe default for a job that
                    # checks out and runs untrusted fork code

permissions: {}   # start from nothing; this job only needs to read code

jobs:
  build:
    runs-on: ubuntu-latest
    permissions:
      contents: read
    steps:
      - uses: actions/checkout@8edcb1bdb4e267140fa742c62e395cd74f332d6 # v4.1.7
        with:
          persist-credentials: false

      - name: Get changed files
        uses: tj-actions/changed-files@ed68ef82c095e0d48ec87eccea555d944a631a4 # v46.0.5 (post-incident, and pinned by SHA regardless)

      - name: Install coverage uploader (Codecov's own official Action, not curl|bash)
        uses: codecov/codecov-action@e28ff129e5465c2c0dcc6f003fc735cb6ae0c673 # v4.5.0

      - name: Run tests
        run: |
          npm install
          npm test
```

**On the four fixes, in order:**

1. **`on: pull_request` instead of `pull_request_target`**: this single-word change means the job runs
   with a `GITHUB_TOKEN` that has **no access to the repository's secrets at all** — even if the checked-
   out fork code is malicious, there's nothing sensitive for it to steal. If a workflow genuinely needs
   `pull_request_target`'s elevated context (e.g., to comment on the PR using a privileged token) *and*
   needs to run fork code, the correct pattern is to split it into two workflows: an unprivileged
   `pull_request`-triggered one that runs untrusted code and uploads its results as an artifact, and a
   separate, privileged `workflow_run`-triggered one that downloads that artifact and does the privileged
   action — never running untrusted code directly inside the privileged context.
2. **Pinned SHA with a version comment**: `# v4.1.7`-style comments preserve human readability (which
   released version this SHA corresponds to) while the SHA itself is what the runner actually checks out
   — a tag can be moved by a compromised maintainer account; a specific commit hash cannot be silently
   changed underneath you. (The exact SHAs shown here are illustrative placeholders for this exercise —
   look up the real current commit SHA for whatever tag you actually intend to pin, from the action's own
   GitHub repository, rather than trusting a hardcoded value in this document.) **Worth noting
   deliberately: this example still uses `tj-actions/changed-files` itself** — the exact action
   compromised in the real 2024 incident — specifically because it makes the lesson concrete: pinned by
   commit SHA, this action is exactly as safe today as any other action, because the 2024 exploit worked
   *only* by pushing malicious code under a mutable tag reference. Pinning by SHA is what would have
   fully prevented that specific incident for any consumer who'd already adopted the practice.
3. **`codecov/codecov-action`, the maintained first-party GitHub Action, instead of `curl | bash`**:
   researching first often reveals that a `curl | bash` installer step exists only because nobody checked
   whether a proper, versioned GitHub Action already does the same job more safely — eliminating the
   pattern entirely is a stronger fix than trying to add checksum verification to a raw shell pipe.
4. **`permissions: {}` at the workflow level, then only `contents: read` at the job level**: this build
   job only ever needs to read the repository's code — it never pushes, never comments, never touches
   packages or issues. Declaring that explicitly means even a fully compromised step in this job (say, a
   malicious transitive npm dependency) inherits a `GITHUB_TOKEN` that can't do anything destructive with
   repository-level access, regardless of what code executes.

**`persist-credentials: false`** on the checkout step is a smaller but genuinely useful addition:
by default, `actions/checkout` leaves the `GITHUB_TOKEN` credential configured in the local git config
for the rest of the job — any subsequent step (including a malicious one) could use it to push commits
or tags. Setting this to `false` removes that persisted credential once checkout is done.

## Task 3 — branch protection as code

```bash
gh api repos/OWNER/REPO/branches/main/protection \
  --method PUT \
  -f required_pull_request_reviews[required_approving_review_count]=1 \
  -f required_signatures=true \
  -F allow_force_pushes=false \
  -F enforce_admins=true \
  -f required_status_checks[strict]=true
```

**Why `enforce_admins=true` matters, specifically:** without it, repository admins can bypass every
other setting in this call — a real, common gap where branch protection looks correctly configured in
the UI but a compromised or careless admin account can still force-push or merge without review. Setting
it explicitly closes that gap.

## See also

The tutorial's own [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
chapter covers the pwn-request pattern, the `tj-actions/changed-files` and Codecov incidents, and pipeline
hardening in full depth.
