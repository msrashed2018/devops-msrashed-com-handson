# Exercise — GitHub Actions Pipeline Hardening

**Covers:** [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
— the pipeline itself as an attack target, and the specific, real GitHub Actions failure patterns behind
genuine incidents.

Do this yourself, in order. Don't open `ANSWER.md` until you've attempted each step.

## Task 1 — find all four problems

`start/.github/workflows/build.yml` contains **four distinct, real security problems**, each matching a
genuine incident pattern named elsewhere in this course. Read the file line by line and write down, for
each one:

1. What exactly is wrong.
2. What a real attacker could actually do because of it.
3. Which real-world incident (named in this course's material) shares the same root cause.

Don't move to Task 2 until you've found all four and written down your reasoning for each — this is the
actual skill being practiced, not just producing a fixed file.

## Task 2 — fix all four in `complete/`

Build `complete/.github/workflows/build.yml` that:

1. Uses the correct trigger for a workflow that checks out and runs untrusted fork code — this is a
   one-word change with a real, specific consequence: name what access is removed as a result.
2. Pins the third-party action to an exact commit SHA, not a mutable tag — look up a real commit SHA for
   any well-known action (e.g. `actions/checkout`) to use as a realistic example, and add a comment
   noting what version/tag that SHA corresponds to (a real convention — pinned-but-labeled).
3. Replaces the `curl | bash` step with a version-pinned, checksum-or-signature-verified install instead
   (or, better: eliminates the need for it entirely if there's a maintained GitHub Action equivalent —
   research whether one exists for this specific tool).
4. Adds an explicit `permissions:` block at the top of the workflow, granting only what this specific
   job actually needs — start from `permissions: {}` (nothing) and add back only what's required, rather
   than starting broad and trying to remove access.

## Task 3 — branch protection, as code

Real branch protection settings should be defined and reviewed the same way any other security control
in this course has been — not just clicked once in a repo's settings page and forgotten. Using the
`gh` CLI (`gh api`), write the exact command(s) to configure the repository's `main` branch to:

1. Require at least one approving review before merge.
2. Require signed, GPG/SSH-verified commits.
3. Disallow force-pushes.

## Acceptance criteria — you're done when:

- [ ] You've written down all four problems, their real-world consequence, and the matching incident,
  before looking at the answer.
- [ ] `complete/.github/workflows/build.yml` uses the correct PR trigger for untrusted fork code.
- [ ] The third-party action is pinned to a commit SHA with a version comment.
- [ ] The `curl | bash` step is replaced or justified with pinning/verification.
- [ ] `complete/.github/workflows/build.yml` has an explicit, minimal `permissions:` block.
- [ ] You have the exact `gh api` command(s) for branch protection (required review, signed commits, no
  force-push).
