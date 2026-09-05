# SAST (Static Application Security Testing) examples

Companion code for [SAST, DAST, SCA & Dependency Scanning](https://craftops.msrashed.com/tutorials/devsecops/02-sast-dast-sca)
on craftops.msrashed.com.

| Example | Pattern |
|---|---|
| [`semgrep-sast-scan`](semgrep-sast-scan/) | Data-flow (taint) analysis catching SQL/command injection, a custom rule, and diff-aware CI with SARIF upload |
| [`sonarqube-quality-gate`](sonarqube-quality-gate/) | Self-hosted SonarQube, a Quality Gate defined via the Web API, enforced as a CI merge gate |

Every example is independently runnable — see its own README for exact prerequisites and commands.
