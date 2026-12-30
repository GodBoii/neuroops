#!/usr/bin/env bash
# Starts the self-hosted model from zero, measures the start, the quality on the
# recorded incidents and the speed, then lets the node go. Needs make gpu-on or
# make cpu-on: it finds which one. One node for 20 to 40 minutes: well under 1 USD.
set -euo pipefail
cd "$(dirname "$0")/.."

NS=llm
TIMEOUT=${TIMEOUT:-1500}
PORT=${PORT:-18000}

now() { date +%s; }
log() { printf '\n\033[1m[%s] %s\033[0m\n' "$(date +%H:%M:%S)" "$*"; }
die() { echo; echo "$*" >&2; exit 1; }
model_node() { kubectl get nodes -l karpenter.sh/nodepool=$POOL -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true; }
node_ready() {
  [[ "$(kubectl get nodes -l karpenter.sh/nodepool=$POOL \
    -o jsonpath='{.items[0].status.conditions[?(@.type=="Ready")].status}' 2>/dev/null)" == True ]]
}
model_ready() { [[ "$(kubectl get deploy llm -n $NS -o jsonpath='{.status.readyReplicas}')" == 1 ]]; }
gone() { [[ -z "$(model_node)" ]]; }
wait_until() { # LABEL START COMMAND
  local label=$1 start=$2; shift 2
  until "$@"; do
    printf '\r  %s: %ss ' "$label" "$(( $(now) - start ))"
    if (( $(now) - start >= TIMEOUT )); then
      echo; kubectl get pods,events -n $NS 2>/dev/null | tail -n 15
      kubectl get nodeclaims 2>/dev/null
      kubectl logs -n kube-system deploy/karpenter --tail=10 2>/dev/null
      die "Timeout. $why"
    fi
    sleep 3
  done
  echo
}

kubectl version --request-timeout=10s >/dev/null 2>&1 || die "Cluster unreachable. New network since make up? Run: make access"
kubectl get scaledobject llm -n $NS >/dev/null 2>&1 || die "The model server is not installed: make gpu-on or make cpu-on"
POOL=$(kubectl get deploy llm -n $NS -o jsonpath='{.spec.template.spec.nodeSelector.karpenter\.sh/nodepool}')
if [[ "$POOL" == gpu ]]; then
  title="Self-hosted model on a GPU" at_once=1,4,8,16 requests=0 timeout=120
  why="A quota of 0 is the usual cause: make gpu-quota"
else
  # About a minute per answer: one at a time, and enough of them for a p95.
  title="Self-hosted model on ARM CPUs" at_once=1 requests=20 timeout=600
  why="Too few vCPUs left in the quota \"All Standard Spot Instance Requests\" is a usual cause"
fi
REPORT=${REPORT:-docs/results/self-hosted-ai-$POOL.md}
gone || die "A node for the model is already on: wait until it is gone, so that the start is measured from zero"

forward=""
cleanup() {
  [[ -z "$forward" ]] || kill "$forward" 2>/dev/null || true
  # KEDA decides again: nothing waits, so it goes back to zero.
  kubectl annotate scaledobject llm -n $NS autoscaling.keda.sh/paused-replicas- >/dev/null 2>&1 || true
}
trap cleanup EXIT

log "1/4 Start from zero"
start=$(now)
kubectl annotate scaledobject llm -n $NS autoscaling.keda.sh/paused-replicas=1 --overwrite >/dev/null
wait_until "waiting for a node" "$start" node_ready
node_s=$(( $(now) - start ))
wait_until "downloading and loading the model" "$start" model_ready
model_s=$(( $(now) - start ))

node=$(model_node)
label() { kubectl get node "$node" -o go-template="{{index .metadata.labels \"$1\"}}"; }
type=$(label node.kubernetes.io/instance-type) capacity=$(label karpenter.sh/capacity-type) zone=$(label topology.kubernetes.io/zone)
if [[ "$capacity" == spot ]]; then
  usd=$(aws ec2 describe-spot-price-history --no-cli-pager --region "${zone%?}" --availability-zone "$zone" \
    --instance-types "$type" --product-descriptions Linux/UNIX --max-items 1 \
    --query 'SpotPriceHistory[0].SpotPrice' --output text | head -n 1)
else
  usd=$(aws pricing get-products --no-cli-pager --region us-east-1 --service-code AmazonEC2 --output json --filters \
    "Type=TERM_MATCH,Field=instanceType,Value=$type" "Type=TERM_MATCH,Field=regionCode,Value=${zone%?}" \
    "Type=TERM_MATCH,Field=operatingSystem,Value=Linux" "Type=TERM_MATCH,Field=preInstalledSw,Value=NA" \
    "Type=TERM_MATCH,Field=tenancy,Value=Shared" "Type=TERM_MATCH,Field=capacitystatus,Value=Used" |
    python3 -c 'import json,sys
t=json.loads(json.load(sys.stdin)["PriceList"][0])["terms"]["OnDemand"]
print(next(iter(next(iter(t.values()))["priceDimensions"].values()))["pricePerUnit"]["USD"])')
fi
echo "  $type, $capacity, $usd USD per hour"

kubectl port-forward -n $NS svc/llm "$PORT:8000" >/dev/null 2>&1 & forward=$!
for _ in $(seq 20); do curl -fsS -m 2 "http://localhost:$PORT/v1/models" >/dev/null 2>&1 && break; sleep 1; done
export NEUROOPS_AI_PROVIDER=openai NEUROOPS_AI_MODEL=neuroops NEUROOPS_AI_OPENAI_URL=http://localhost:$PORT
export NEUROOPS_AI_TIMEOUT_SECONDS=$timeout NEUROOPS_NODE_USD_PER_HOUR=$usd
export NEUROOPS_LOAD_AT_ONCE=$at_once NEUROOPS_LOAD_REQUESTS=$requests
tmp=$(mktemp -d)

log "2/4 Quality: the recorded incidents"
NEUROOPS_EVAL=1 NEUROOPS_EVAL_REPORT="$tmp/eval.md" go test ./pkg/ai -run TestEval -count=1 -v -timeout 60m ||
  echo "Some answers are wrong: they are in the report"
log "3/4 Speed: ${at_once//,/, } at once"
NEUROOPS_LOAD=1 NEUROOPS_LOAD_REPORT="$tmp/load.md" go test ./pkg/ai -run TestLoad -count=1 -v -timeout 90m
[[ -s "$tmp/eval.md" && -s "$tmp/load.md" ]] || die "No result to write"

log "4/4 Let the node go"
cleanup; forward=""
stop=$(now)
wait_until "waiting for the node to leave" "$stop" gone
gone_s=$(( $(now) - stop ))

mkdir -p "$(dirname "$REPORT")"
{
  echo "# $title"
  echo
  echo "Measured on $(date -u +%Y-%m-%d) with \`scripts/ai-bench.sh\`, on one $type ($capacity, $usd USD per hour)."
  echo
  echo "| Step | Time |"
  echo "| --- | --- |"
  echo "| From zero to a node | ${node_s} s |"
  echo "| From zero to a model that answers | ${model_s} s |"
  echo "| From the last request to no node | ${gone_s} s |"
  echo
  echo "## Speed"
  echo
  echo "Different incidents, sent through \`kubectl port-forward\`. The price is that of the node, busy all the time."
  echo
  cat "$tmp/load.md"
  echo
  echo "## Quality"
  echo
  sed -n '/^| Incident/,$p' "$tmp/eval.md"
} > "$REPORT"
log "Written: $REPORT"
sed -n '3,20p' "$REPORT"
