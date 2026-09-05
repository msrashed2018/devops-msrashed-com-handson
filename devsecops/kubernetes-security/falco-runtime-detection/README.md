# Runtime Security Detection with Falco

**What you'll learn:** Falco as a behavior-based runtime detection layer — triggering a real default
rule by spawning a shell inside a container, writing a custom rule for a house-specific threat (an
attacker reading an AWS credentials file), and precisely what this detection layer catches that every
prevention-focused control in this series structurally cannot.

**Prerequisites:** [kind](https://kind.sigs.k8s.io/), `kubectl`, `helm`. A Linux kernel 5.8+ (Falco's
modern eBPF driver) — see the note in `QUESTION.md` if your environment can't meet this.

**Related tutorial:** [Container & Kubernetes Security](https://craftops.msrashed.com/tutorials/devsecops/03-container-and-kubernetes-security)

**Related cheat sheet:** [falco](https://craftops.msrashed.com/cheatsheets/falco)

This is a **guided-practice example** — see `QUESTION.md` for the exercise and `ANSWER.md` for the
reference walkthrough. Do the exercise yourself before reading the answer.

## Repository structure

```
init/         — bootstrap only, no Falco installed yet
start/        — a normal, unremarkable pod — this demo is about detecting BEHAVIOR, not fixing a
                misconfiguration, so there's nothing to harden in the manifest itself
QUESTION.md   — the exercise: install Falco, trigger a default rule, write a custom rule, then reason
                about what this layer uniquely catches
ANSWER.md     — full reference walkthrough — read after attempting, not before
complete/     — YOU build this (per QUESTION.md) — not pre-provided
```

## Run it

Start with `QUESTION.md`. It walks you through installing Falco via Helm and building `complete/` step
by step.

## Clean up

```bash
kind delete cluster
```
