# devops-msrashed-com-handson — project guide for agents

This is the companion hands-on code repo for **devops.msrashed.com** (a DevOps/SRE/Platform Engineering
tutorial site, source at `/workspace/me/repositories/msrashed-website`, a **private** repo — this repo is
**public**, a genuinely different trust boundary, see `.claude/rules/no-secrets-public-repo.md`).

## What this repo is for

Tutorials on devops.msrashed.com used to only show inline snippets. This repo gives readers something
real to `git clone` and run — laid out as `<domain>/<technology>/<example-name>/`, each example with
`init/` (empty starting point), `start/` (the naive "before" state), and `complete/` (the fully realized
pattern the tutorial teaches). `<domain>` reuses the website's own domain taxonomy
(`msrashed-website/src/config/topics.yaml`) rather than a repo-local vocabulary, so the structure here
stays predictable to anyone who already knows the site. `examples.yaml` at the repo root is the single
source of truth for the full catalog. See `.claude/rules/example-structure.md` for the exact contract
every example follows, and `.claude/commands/add-example.md` for how to add a new one consistently.

## How this repo is referenced from devops.msrashed.com

The website embeds this repo's *real*, build-time-fetched directory structure into tutorial pages via a
`` ```repo-tree``` `` fenced block — never a hand-typed tree, which would silently drift from what's
actually here. See `msrashed-website`'s `.claude/rules/repo-tree-embed.md` and
`.claude/rules/handson-repo-reference.md` for the mechanism and the standard callout phrasing used in
prose. This means: **keep directory structure changes intentional** — the website's build re-fetches
this repo's tree, so a stray file or an unfinished half-renamed directory shows up on the live site.

## Non-negotiable rules

- `.claude/rules/example-structure.md` — the init/start/complete + README contract.
- `.claude/rules/no-secrets-public-repo.md` — **this repo is public**, read it before every commit, not
  just once.

## Verify

There's no build step for this repo itself — it's example code, not an application. Verification is
per-example: each `complete/` must be spun up and confirmed working locally (kind/k3d cluster + real
tool install, or the equivalent for the technology) before it's considered done. Don't claim an example
works without having actually run it.
