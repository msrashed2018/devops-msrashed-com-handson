# Example structure — the contract every example in this repo follows

Applies to every directory under a technology folder (`gitops-argocd/`, and any future `terraform/`,
`ansible/`, etc.). Read this before adding a new example, in this repo or from `devops.msrashed.com`'s
own agents deciding whether an example needs adding.

## Layout

```
<technology>/<example-name>/
  README.md      — required, see template below
  init/           — the empty starting point: bootstrap only (cluster namespace, provider config,
                    inventory skeleton — whatever "nothing built yet" means for this technology)
  start/          — the naive/before state: what someone typically has BEFORE learning the pattern
                    this example teaches (e.g. one flat manifest set, no environment split)
  complete/       — the fully realized pattern, matching exactly what the companion tutorial chapter
                    on devops.msrashed.com teaches
```

`<example-name>` is kebab-case, descriptive of the pattern, not the tool (`multi-env-app-of-apps`, not
`argocd-example-2`). One example = one pattern, not a grab-bag of unrelated concepts.

## Per-example README template

```markdown
# <Example Title>

**What you'll learn:** one or two sentences — the specific pattern, not a tool description.
**Prerequisites:** exact tool + version list (kind, kubectl, argocd CLI, ...).
**Related tutorial:** [devops.msrashed.com/tutorials/.../chapter-slug](https://devops.msrashed.com/tutorials/...)

## Repository structure
(short description of what's inside init/ vs start/ vs complete/ for THIS example specifically)

## Run it
\`\`\`bash
# exact, copy-pasteable commands, in order, from a clean environment
\`\`\`

## Clean up
\`\`\`bash
# exact teardown commands — never leave a reader with dangling local clusters/resources
\`\`\`
```

## Non-negotiable

- **`complete/` must be actually deployable and verified locally** before the tutorial referencing it
  is published — a kind/k3d cluster spin-up + real tool install + confirmed working state, not just
  YAML that looks plausible. If you can't verify it in this environment, say so explicitly rather than
  claiming it's done.
- **Never commit real secrets, credentials, kubeconfigs, or cloud account IDs** — see
  `.claude/rules/no-secrets-public-repo.md`, this repo is public.
- Every example must be traceable to exactly one tutorial chapter on devops.msrashed.com via its
  README's "Related tutorial" line. An example with no tutorial referencing it is dead weight — either
  the tutorial is missing (flag it) or the example shouldn't exist yet.
- Update the root `README.md`'s catalog table and the technology folder's own `README.md` index in the
  same change that adds a new example — an example not listed there is effectively invisible.
