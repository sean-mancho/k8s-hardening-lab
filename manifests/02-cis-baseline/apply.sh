#!/usr/bin/env bash
set -euo pipefail
# Post 2: run kube-bench once on the control plane and once on a worker, as Jobs.
# Safe to rerun: an unchanged Job is left as it is. A Job's pod template can't change, so to scan
# again, delete the old Jobs first: kubectl -n kube-bench delete jobs -l hardening-lab/post=02

cd "$(dirname "$0")"
kubectl apply -f 10-namespace.yaml
kubectl apply -f 20-job-control-plane.yaml -f 30-job-worker.yaml
