# Roadmap

NeuroOps is built in small sprints. This page says what comes next and, as important, what does not.

## v1.0: detect, explain, propose

- Five failures detected; fixes proposed as pull requests, within a policy
- Optional AI advisor for the failures no rule can fix
- `kubectl neuroops`, Helm chart, signed images
- Reference architecture on AWS, with measured results

## v1.1: a model in your own cluster

- Any server with the OpenAI API, so that the incident data stays in the cluster
- vLLM on a GPU that starts from zero, [measured on EKS](results.md#the-same-incidents-on-a-gpu-in-the-cluster)
- Install scripts for macOS, Linux and Windows

## v1.2: easier to install, safer to trust

| Topic | Issue |
| --- | --- |
| The pull request says if the fix worked | [#148](https://github.com/SamyBaouche/neuroops/issues/148) |
| `kubectl neuroops init`, the configuration in a few questions | [#149](https://github.com/SamyBaouche/neuroops/issues/149) |
| Protected `main`, pinned GitHub Actions | [#143](https://github.com/SamyBaouche/neuroops/issues/143), [#146](https://github.com/SamyBaouche/neuroops/issues/146), [#147](https://github.com/SamyBaouche/neuroops/issues/147) |
| AI: valid answers from Ollama, no memory increase without proof | [#144](https://github.com/SamyBaouche/neuroops/issues/144), [#145](https://github.com/SamyBaouche/neuroops/issues/145) |
| GPU: cost alerts and a dashboard | [#168](https://github.com/SamyBaouche/neuroops/issues/168), [#169](https://github.com/SamyBaouche/neuroops/issues/169) |
| AI: from 7 to 30 recorded incidents | [#150](https://github.com/SamyBaouche/neuroops/issues/150) |
| CLI: `--watch`, `--since`, Homebrew and Scoop | [#151](https://github.com/SamyBaouche/neuroops/issues/151), [#114](https://github.com/SamyBaouche/neuroops/issues/114), [#152](https://github.com/SamyBaouche/neuroops/issues/152) |
| More failures to diagnose | [#108](https://github.com/SamyBaouche/neuroops/issues/108), [#109](https://github.com/SamyBaouche/neuroops/issues/109), [#110](https://github.com/SamyBaouche/neuroops/issues/110), [#111](https://github.com/SamyBaouche/neuroops/issues/111), [#112](https://github.com/SamyBaouche/neuroops/issues/112) |
| Documentation and Artifact Hub | [#113](https://github.com/SamyBaouche/neuroops/issues/113), [#115](https://github.com/SamyBaouche/neuroops/issues/115), [#153](https://github.com/SamyBaouche/neuroops/issues/153) |

Many of these are [good first issues](https://github.com/SamyBaouche/neuroops/issues?q=is%3Aissue%20is%3Aopen%20label%3A%22good%20first%20issue%22).

## v1.3: remember, and see what users see

| Topic | Issue |
| --- | --- |
| `Incident` resource, a history that survives a restart | [#155](https://github.com/SamyBaouche/neuroops/issues/155), [#154](https://github.com/SamyBaouche/neuroops/issues/154) |
| A service whose SLO is failing, with healthy pods | [#156](https://github.com/SamyBaouche/neuroops/issues/156) |
| Postmortem written from an incident | [#157](https://github.com/SamyBaouche/neuroops/issues/157) |
| StatefulSets and DaemonSets | [#158](https://github.com/SamyBaouche/neuroops/issues/158) |

## Later

| Topic | Issue |
| --- | --- |
| Jobs and CronJobs | [#159](https://github.com/SamyBaouche/neuroops/issues/159) |
| Kustomize and plain YAML repositories | [#160](https://github.com/SamyBaouche/neuroops/issues/160) |
| GitLab, Flux | [#116](https://github.com/SamyBaouche/neuroops/issues/116), [#117](https://github.com/SamyBaouche/neuroops/issues/117) |
| AI: similar past incidents | [#162](https://github.com/SamyBaouche/neuroops/issues/162) |
| Right-sizing, GPU workloads | [#118](https://github.com/SamyBaouche/neuroops/issues/118), [#119](https://github.com/SamyBaouche/neuroops/issues/119) |
| AWS: serverless pipeline, several accounts, security, production profile, cost export, backups | [#43](https://github.com/SamyBaouche/neuroops/issues/43), [#44](https://github.com/SamyBaouche/neuroops/issues/44), [#45](https://github.com/SamyBaouche/neuroops/issues/45), [#46](https://github.com/SamyBaouche/neuroops/issues/46), [#47](https://github.com/SamyBaouche/neuroops/issues/47), [#74](https://github.com/SamyBaouche/neuroops/issues/74) |

## Not planned

- **An AI that acts alone on the cluster.** It advises, a human decides
  ([ADR 0004](adr/0004-ai-advisor-not-actor.md)).
- **A hosted service.** NeuroOps runs in your cluster.
- **Replacing Prometheus or your alerts.** NeuroOps starts where the alert ends.

An idea? Open a [feature request](https://github.com/SamyBaouche/neuroops/issues/new/choose).
