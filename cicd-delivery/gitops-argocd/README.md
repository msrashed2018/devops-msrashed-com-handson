# GitOps / ArgoCD examples

Companion code for [GitOps Repository Structures & Advanced Patterns](https://craftops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`app-of-apps`](app-of-apps/) | App-of-Apps + Kustomize overlays for dev/staging/prod, with a manual production promotion gate |
| [`hub-and-spoke`](hub-and-spoke/) | Hub-and-Spoke architecture — ApplicationSet Cluster generator fans one workload to every registered cluster |
| [`gitops-bridge`](gitops-bridge/) | GitOps Bridge — workload/addon split, cluster metadata selects per-cloud addon config |

Every example is independently runnable — see its own README for exact prerequisites and commands.
