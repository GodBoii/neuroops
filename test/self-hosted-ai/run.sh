#!/usr/bin/env bash
# The CPU model server on kind: KEDA starts it when an incident waits, it answers
# the prompt of the operator, KEDA stops it. No AWS: the node pool is left out,
# the model is tiny, and Prometheus is replaced by a server that says 0 or 1.
set -euo pipefail
cd "$(dirname "$0")/../.."

KEDA_VERSION=$(sed -n 's/^ *targetRevision: //p' argocd/optional/keda.yaml)
MODEL=${MODEL:-qwen2.5:1.5b}
waiting() { kubectl exec -n monitoring deploy/fake-prometheus -- sh -c "echo $1 > /tmp/waiting"; }
replicas() { kubectl get deploy llm -n llm -o jsonpath='{.spec.replicas}'; }
debug() {
  kubectl get pods,scaledobjects,hpa -n llm; kubectl describe pods -n llm | tail -n 40
  kubectl logs -n llm -l app.kubernetes.io/name=llm --all-containers --tail=30 || true
  kubectl logs -n keda -l app=keda-operator --tail=20 || true
}
trap '[[ $? -eq 0 ]] || debug' EXIT

helm upgrade --install keda keda --repo https://kedacore.github.io/charts --version "$KEDA_VERSION" \
  -n keda --create-namespace --wait --timeout 5m

kubectl create namespace monitoring
kubectl apply -n monitoring -f test/self-hosted-ai/fake-prometheus.yaml
kubectl rollout status -n monitoring deploy/fake-prometheus --timeout=3m

kubectl create namespace llm
kubectl kustomize argocd/platform/self-hosted-ai/cpu | python3 test/self-hosted-ai/for_kind.py "$MODEL" | kubectl apply -n llm -f -
kubectl wait scaledobject llm -n llm --for=condition=Ready --timeout=2m
[[ "$(replicas)" == 0 ]] || { echo "It must start at zero"; exit 1; }

echo "== An incident waits"
waiting 1
start=$(date +%s)
until [[ "$(replicas)" == 1 ]]; do sleep 2; (( $(date +%s) - start < 120 )) || { echo "KEDA did not start it"; exit 1; }; done
echo "started by KEDA after $(( $(date +%s) - start ))s"
kubectl rollout status -n llm deploy/llm --timeout=10m
echo "ready after $(( $(date +%s) - start ))s"

echo "== The operator's prompt gets a valid answer"
kubectl port-forward -n llm svc/llm 18000:8000 >/dev/null & forward=$!
sleep 5
NEUROOPS_AI_PROVIDER=openai NEUROOPS_AI_MODEL=neuroops NEUROOPS_AI_OPENAI_URL=http://localhost:18000 \
  NEUROOPS_AI_TIMEOUT_SECONDS=300 NEUROOPS_LOAD=1 NEUROOPS_LOAD_AT_ONCE=1 NEUROOPS_LOAD_REQUESTS=3 \
  go test ./pkg/ai -run TestLoad -count=1 -v -timeout 20m
kill $forward

echo "== Nothing waits any more"
waiting 0
start=$(date +%s)
until [[ "$(replicas)" == 0 ]]; do sleep 3; (( $(date +%s) - start < 300 )) || { echo "KEDA did not stop it"; exit 1; }; done
echo "stopped after $(( $(date +%s) - start ))s"
