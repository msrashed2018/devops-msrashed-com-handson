# Example structure — the contract every example in this repo follows

Applies to every directory under a domain folder (`cicd-delivery/`, and any future domain folder — see
"Domains" below). Read this before adding a new example, in this repo or from `devops.msrashed.com`'s
own agents deciding whether an example needs adding.

## Layout — three levels: domain → technology → example

```
<domain>/<technology>/<example-name>/
  README.md      — required, see template below
  init/           — the empty starting point: bootstrap only (cluster namespace, provider config,
                    inventory skeleton — whatever "nothing built yet" means for this technology)
  start/          — the naive/before state: what someone typically has BEFORE learning the pattern
                    this example teaches (e.g. one flat manifest set, no environment split)
  complete/       — the fully realized pattern, matching exactly what the companion tutorial chapter
                    on devops.msrashed.com teaches
```

### Domains — must match `devops.msrashed.com`'s own taxonomy, never a parallel vocabulary

`<domain>` is one of the domain ids in the website's `src/config/topics.yaml` (e.g. `cicd-delivery`,
`infrastructure-as-code`, `cloud-platforms`, `containers-orchestration`) — the same 15-domain taxonomy
the website itself groups all four content pillars under. **Do not invent a new domain name here that
doesn't exist there.** If a domain folder doesn't exist yet in this repo, create it the first time an
example needs it — folders are created on demand, not pre-scaffolded speculatively.

An example that genuinely spans two domains (e.g. "GitOps for Terraform" touches both `cicd-delivery`
and `infrastructure-as-code`) still lives under **one** primary domain folder — pick the one the
tutorial chapter itself lives under, and note the secondary relevance in the example's own README. This
mirrors the website's own rule for pillar folders vs. topics (`topic-registry.md`): never duplicate a
directory to represent overlap, one clear home plus a cross-reference.

### Technology — one folder per tool/ecosystem within a domain

`<technology>` groups examples that use the same tool (`gitops-argocd`, `terraform`, `ansible`). A
domain can (and will, over time) hold multiple technology folders — e.g. `cicd-delivery/` might later
also hold `cicd-delivery/progressive-delivery/` for Argo Rollouts examples alongside `gitops-argocd/`.

### Example name — lead with the recognized industry term

`<example-name>` is kebab-case and **leads with the recognized industry term for the pattern**, not a
generic description or the tool name — `app-of-apps`, not `multi-env-app-of-apps` or `argocd-example-2`.
If the pattern has an official/widely-used name (check the tool's own docs and how well-known reference
repos name it), use that name verbatim as the directory name. One example = one pattern, not a grab-bag
of unrelated concepts.

## `examples.yaml` — the single source of truth, update it with every change

The repo root's `examples.yaml` lists every domain → technology → example with its path, one-line
"teaches" summary, and tutorial link. **Update it in the same change** that adds, moves, or renames an
example — this is exactly the drift problem `devops.msrashed.com`'s own `topics.yaml` was built to
solve for content navigation, applied here to this repo's own catalog. README tables (root + per-domain)
must match what's in `examples.yaml`; if they ever disagree, `examples.yaml` is authoritative.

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
- Update `examples.yaml`, the root `README.md`'s catalog table, and the domain/technology folder's own
  `README.md` index — all in the same change that adds a new example. An example not listed in all
  three is effectively invisible.
