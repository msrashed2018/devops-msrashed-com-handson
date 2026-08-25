---
description: Scaffold a new hands-on example in this repo, following the required domain/technology/init-start-complete structure
argument-hint: <domain>/<technology>/<example-name> — <one-line description>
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
2. **Pick the domain** — it must match a domain id in devops.msrashed.com's `src/config/topics.yaml`
   (check that file, don't guess). If the example genuinely spans two domains, still pick ONE primary
   domain folder — note the secondary relevance in the README, don't duplicate the directory.
3. **Create the directory**: `<domain>/<technology>/<example-name>/` with `init/`, `start/`, `complete/`
   subdirectories. `<technology>` groups examples using the same tool within that domain (create it if
   this is the first example for that tool). `<example-name>` leads with the recognized industry term
   for the pattern (`example-structure.md`) — check the tool's own docs for the official name before
   inventing one.
4. **Write `init/`** — the empty starting point for this technology (bootstrap only, nothing built).
5. **Write `start/`** — the naive/before state the tutorial contrasts against.
6. **Write `complete/`** — the fully realized pattern. This is the one that must actually work: spin up
   a real local environment (kind/k3d cluster, a scratch directory for Terraform, etc.), run it,
   confirm it converges to the expected state, THEN write the files from what you verified — not the
   other way around.
7. **Write `README.md`** for the example, following the exact template in `example-structure.md`.
8. **Update `examples.yaml`** (the root catalog — single source of truth), the domain/technology
   folder's own `README.md` index (create it if new), and the **root `README.md`'s catalog table** — all
   in the same change, not a follow-up. An example missing from any of these is effectively invisible.
9. **Run the no-secrets check** from `no-secrets-public-repo.md` before committing anything.
