"""Adapts the CPU model server to a small kind node: no node pool, a tiny model."""

import sys

import yaml

docs = [d for d in yaml.safe_load_all(sys.stdin) if d and "karpenter" not in d["apiVersion"]]
for d in docs:
    if d["kind"] == "Deployment":
        pod = d["spec"]["template"]["spec"]
        del pod["nodeSelector"]
        for c in pod["initContainers"] + pod["containers"]:
            c["env"] = [{"name": "MODEL", "value": sys.argv[1]} if e["name"] == "MODEL" else e for e in c["env"]]
        pod["containers"][0]["resources"] = {"requests": {"cpu": "1", "memory": "2Gi"}}
yaml.safe_dump_all(docs, sys.stdout)
