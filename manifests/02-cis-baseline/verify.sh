#!/usr/bin/env bash
set -euo pipefail
# Post 2's "Verify it": both scans finished and printed a score. A baseline is expected to have
# FAILs, so they don't fail this check; a scan that didn't finish or printed no summary does

for job in kube-bench-control-plane kube-bench-worker; do
  kubectl -n kube-bench wait --for=condition=complete "job/$job" --timeout=5m >/dev/null ||
    { echo "$job didn't complete: kubectl -n kube-bench logs job/$job" >&2; exit 1; }
  logs=$(kubectl -n kube-bench logs "job/$job")
  grep -q '^== Summary ' <<< "$logs" || { echo "$job printed no summary" >&2; exit 1; }
  echo "$job: $(grep -A3 '^== Summary ' <<< "$logs" | tail -3 | awk '{ print $1, $3 }' | paste -sd' ' -)"
done
