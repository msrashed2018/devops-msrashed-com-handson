# craftops-handson

Hands-on, runnable companion code for [craftops.msrashed.com](https://craftops.msrashed.com) — a DevOps /
SRE / Platform Engineering tutorial and cheat-sheet site. Every example here is `git clone`-able and
maps to a specific tutorial chapter: clone it, run it, see the pattern actually working instead of just
reading about it.

**Full catalog:** [`examples.yaml`](examples.yaml) is the single source of truth for every example in
this repo — the table below is kept in sync with it by hand; if they ever disagree, trust the YAML.

## Examples

| Domain | Technology | Example | What it teaches | Tutorial |
|---|---|---|---|---|
| CI/CD & Delivery | GitOps / ArgoCD | [`app-of-apps`](cicd-delivery/gitops-argocd/app-of-apps/) | App-of-Apps pattern + Kustomize overlays for dev/staging/prod promotion | [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |
| CI/CD & Delivery | GitOps / ArgoCD | [`hub-and-spoke`](cicd-delivery/gitops-argocd/hub-and-spoke/) | Hub-and-Spoke multi-cluster management with ApplicationSet cluster generators | [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |
| CI/CD & Delivery | GitOps / ArgoCD | [`gitops-bridge`](cicd-delivery/gitops-argocd/gitops-bridge/) | GitOps Bridge pattern — addons/workloads split driving clusters across multiple "clouds" from one repo | [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive) |
| DevSecOps | *(20 examples across 10 technology folders)* | see [`devsecops/README.md`](devsecops/README.md) | Guided-practice hands-on labs for the full DevSecOps tutorial series — secret scanning, SAST/DAST/SCA, container/Kubernetes security, secrets management, IaC scanning, supply chain security, and a capstone GitHub Actions pipeline | [DevSecOps series](https://craftops.msrashed.com/tutorials/devsecops) |
| Cloud Platforms | AWS *(3 services so far: Config, Organizations & Control Tower, IAM Identity Center; 12 practice-mode examples total)* | see [`cloud-platforms/README.md`](cloud-platforms/README.md) | Per-AWS-service hands-on labs, each service gets a comprehensive standalone `TUTORIAL.md` plus up to 4 guided-practice examples teaching the same real scenario via Console, CLI, Terraform, and CloudFormation | [AWS Cloud Architecture series](https://craftops.msrashed.com/tutorials/aws-cloud-architecture) |

More domains and technologies (Infrastructure as Code → Terraform/Ansible, GCP, Azure, and others) are
added as their matching tutorials are written or extended — see `.claude/commands/add-example.md` for
how a new one gets added consistently.

## Repository structure

```
<domain>/<technology>/<example-name>/
  README.md      — what it teaches, prerequisites, how to run it, how to clean up
  init/           — the empty starting point (bootstrap only, nothing built yet)
  start/          — the naive "before" state — what most people have before learning the pattern
  complete/       — the fully realized pattern, exactly matching the tutorial chapter
```

`<domain>` matches a domain id in craftops.msrashed.com's own `src/config/topics.yaml` — the same
15-domain taxonomy the site groups all its content under (CI/CD & Delivery, Infrastructure as Code,
Cloud Platforms, Containers & Orchestration, ...). This repo deliberately reuses that vocabulary rather
than inventing its own, so the structure here stays predictable to anyone who already knows the site.
`<technology>` groups examples using the same tool within a domain — a domain can hold several
technology folders over time (e.g. `cicd-delivery/` may later hold `progressive-delivery/` alongside
`gitops-argocd/`). Domain and technology folders are created on demand, not pre-scaffolded speculatively.

**Exception:** a topic with enough of its own demos can get a fully-separated top-level folder named
after the topic instead of nesting under its domain — `devsecops/` (topic id under the
`security-compliance` domain) is the first example of this. Some `devsecops/` examples are also
**guided-practice examples**: instead of a pre-built `complete/`, they ship a `QUESTION.md` (the
exercise) and `ANSWER.md` (the reference walkthrough), and you build `complete/` yourself. See
`.claude/rules/example-structure.md` for the full contract.

**Second exception:** `cloud-platforms/aws/` nests one extra "service" level
(`cloud-platforms/aws/<service>/<example-name>/`) since AWS has too many independently-example-worthy
services to list flat — each service directory carries a comprehensive standalone `TUTORIAL.md` plus up
to four sibling guided-practice examples teaching the same real scenario via Console, CLI, Terraform, and
CloudFormation. See `.claude/rules/example-structure.md`'s "Service groups"/"Practice modes" sections and
`.claude/rules/aws-handson.md`.

Every example is independently runnable — you don't need anything from a sibling example. See each
example's own README for exact prerequisites and commands.

## Conventions this repo follows

- **Structure mirrors craftops.msrashed.com's own domain taxonomy** — see above — instead of an ad-hoc,
  repo-local vocabulary that would drift from the site over time.
- **One example = one pattern.** Not a grab-bag of unrelated concepts under one directory.
- **`complete/` is always actually deployable and verified**, not just plausible-looking config —
  spun up against a real local environment (kind/k3d for Kubernetes examples) before being published.
- **This repo is public.** No real credentials, kubeconfigs, account IDs, or `.tfvars` with real values
  ever get committed — see `.claude/rules/no-secrets-public-repo.md`. Placeholders only.
- Full structural contract: `.claude/rules/example-structure.md`.

## License

[MIT](LICENSE).
