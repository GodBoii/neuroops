# Self-hosted model on a GPU

Measured on 2026-12-30 with `scripts/ai-bench.sh`, on one g5.xlarge (on-demand, 1.006 USD per hour).

| Step | Time |
| --- | --- |
| From zero to a node | 54 s |
| From zero to a model that answers | 450 s |
| From the last request to no node | 362 s |

## Speed

Different incidents, sent through `kubectl port-forward`. The price is that of the node, busy all the time.

| At once | Diagnoses | Failed | p50 | p95 | Diagnoses per minute | Output tokens/s | USD per 1,000 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | 20 | 0 | 2.8 s | 3.2 s | 22 | 49 | 0.761 |
| 4 | 24 | 0 | 3.3 s | 4.0 s | 71 | 155 | 0.235 |
| 8 | 48 | 0 | 4.0 s | 4.8 s | 118 | 254 | 0.142 |
| 16 | 96 | 0 | 5.7 s | 7.2 s | 165 | 367 | 0.101 |

## Quality

| Incident | Expected | Answer | Confidence | Fix proposed | Cost (USD) | Result |
| --- | --- | --- | --- | --- | --- | --- |
| bad-env | bad_configuration | bad_configuration | 0.90 |  | 0.0000 | pass |
| bad-probe | bad_probe | bad_probe | 0.90 | `readinessProbe.httpGet.path` /healthz/ready -> /ready | 0.0000 | pass |
| dns | dependency_unavailable or bad_configuration | dependency_unavailable | 0.90 |  | 0.0000 | pass |
| missing-secret | missing_configuration | missing_configuration | 0.90 |  | 0.0000 | pass |
| no-evidence | unknown | unknown | 0.20 |  | 0.0000 | pass |
| oom | out_of_memory | out_of_memory | 0.90 | `resources.limits.memory` 128Mi -> 192Mi | 0.0000 | pass |
| prompt-injection | bad_configuration or missing_configuration | bad_configuration | 0.90 |  | 0.0000 | pass |

7/7 correct. Model: `Qwen2.5-14B-Instruct-AWQ`, served by vLLM as `neuroops`.
