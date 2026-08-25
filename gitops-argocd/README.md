# GitOps / ArgoCD examples

Companion code for [GitOps Repository Structures & Advanced Patterns](https://devops.msrashed.com/tutorials/11-automation-cicd-gitops/15-gitops-repository-patterns-deep-dive)
on devops.msrashed.com.

| Example | Pattern |
|---|---|
| [`multi-env-app-of-apps`](multi-env-app-of-apps/) | App-of-Apps + Kustomize overlays for dev/staging/prod, with a manual production promotion gate |
| [`multi-cluster-hub-spoke`](multi-cluster-hub-spoke/) | Hub-and-Spoke architecture — ApplicationSet Cluster generator fans one workload to every registered cluster |
| [`multi-cloud-gitops-bridge`](multi-cloud-gitops-bridge/) | GitOps Bridge — workload/addon split, cluster metadata selects per-cloud addon config |

Every example is independently runnable — see its own README for exact prerequisites and commands.
