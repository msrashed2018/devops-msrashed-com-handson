# IaC scanning examples

Companion code for [CI/CD & Supply Chain Security](https://craftops.msrashed.com/tutorials/devsecops/05-cicd-pipeline-security-and-supply-chain)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`terraform-misconfig-scanning`](terraform-misconfig-scanning/) | tfsec + Checkov catching an unencrypted/public RDS instance and a wildcard IAM policy before `terraform apply` |

Every example is independently runnable — see its own README for exact prerequisites and commands.
