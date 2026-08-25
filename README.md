# devops-msrashed-com-handson

Hands-on, runnable companion code for [devops.msrashed.com](https://devops.msrashed.com) — a DevOps /
SRE / Platform Engineering tutorial and cheat-sheet site. Every example here is `git clone`-able and
maps to a specific tutorial chapter: clone it, run it, see the pattern actually working instead of just
reading about it.

## Examples

| Technology | Example | What it teaches | Tutorial |
|---|---|---|---|
| GitOps / ArgoCD | [`multi-env-app-of-apps`](gitops-argocd/multi-env-app-of-apps/) | App-of-Apps pattern + Kustomize overlays for dev/staging/prod promotion | [GitOps Repository Structures & Advanced Patterns](https://devops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |
| GitOps / ArgoCD | [`multi-cluster-hub-spoke`](gitops-argocd/multi-cluster-hub-spoke/) | Hub-and-Spoke multi-cluster management with ApplicationSet cluster generators | [GitOps Repository Structures & Advanced Patterns](https://devops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |
| GitOps / ArgoCD | [`multi-cloud-gitops-bridge`](gitops-argocd/multi-cloud-gitops-bridge/) | GitOps Bridge pattern — addons/workloads split driving clusters across multiple "clouds" from one repo | [GitOps Repository Structures & Advanced Patterns](https://devops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |

More technologies (Terraform, Ansible, and others) are added as their matching tutorials are written or
extended — see `.claude/commands/add-example.md` for how a new one gets added consistently.

## Repository structure

```
<technology>/<example-name>/
  README.md      — what it teaches, prerequisites, how to run it, how to clean up
  init/           — the empty starting point (bootstrap only, nothing built yet)
  start/          — the naive "before" state — what most people have before learning the pattern
  complete/       — the fully realized pattern, exactly matching the tutorial chapter
```

Every example is independently runnable — you don't need anything from a sibling example. See each
example's own README for exact prerequisites and commands.

## Conventions this repo follows

- **One example = one pattern.** Not a grab-bag of unrelated concepts under one directory.
- **`complete/` is always actually deployable and verified**, not just plausible-looking config —
  spun up against a real local environment (kind/k3d for Kubernetes examples) before being published.
- **This repo is public.** No real credentials, kubeconfigs, account IDs, or `.tfvars` with real values
  ever get committed — see `.claude/rules/no-secrets-public-repo.md`. Placeholders only.
- Full structural contract: `.claude/rules/example-structure.md`.

## License

[MIT](LICENSE).
