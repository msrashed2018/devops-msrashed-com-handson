---
description: Scaffold a new hands-on example in this repo, following the required init/start/complete structure
argument-hint: <technology>/<example-name> — <one-line description>
---

# Add Example: $ARGUMENTS

**Task:** scaffold a new hands-on example under this repo, matching a specific tutorial chapter on
devops.msrashed.com. Read `.claude/rules/example-structure.md` and `.claude/rules/no-secrets-public-repo.md`
in full before creating anything — they're the binding contract for structure and safety, this command
just walks the steps.

## Steps

1. **Confirm the tutorial chapter exists or is being written alongside this example** — an example with
   no matching tutorial is dead weight (`example-structure.md`). Get the exact chapter URL/path before
   writing the README.
2. **Create the directory**: `<technology>/<example-name>/` with `init/`, `start/`, `complete/`
   subdirectories, kebab-case name, one pattern per example.
3. **Write `init/`** — the empty starting point for this technology (bootstrap only, nothing built).
4. **Write `start/`** — the naive/before state the tutorial contrasts against.
5. **Write `complete/`** — the fully realized pattern. This is the one that must actually work: spin up
   a real local environment (kind/k3d cluster, a scratch directory for Terraform, etc.), run it,
   confirm it converges to the expected state, THEN write the files from what you verified — not the
   other way around.
6. **Write `README.md`** for the example, following the exact template in `example-structure.md`.
7. **Update the technology folder's `README.md`** (create it if this is the first example for that
   technology) and the **root `README.md`'s catalog table** — same change, not a follow-up.
8. **Run the no-secrets check** from `no-secrets-public-repo.md` before committing anything.
9. If this introduces a brand-new technology folder (not `gitops-argocd/`), also add its row to the
   root README's "Repository Structure" section.
