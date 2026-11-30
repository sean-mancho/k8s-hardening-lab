# 02-cis-baseline

Post 2, *Scoring a Fresh Cluster with kube-bench*: a baseline score against the CIS Kubernetes
Benchmark, and a check of the installed Kubernetes binaries. **Changes nothing on the cluster** apart
from adding the `kube-bench` namespace and its two Jobs.

**Needs:** a kubeadm cluster (`ep01`). **Pinned:** kube-bench v0.17.0 (image by digest),
`--benchmark cis-2.0`, the benchmark kube-bench maps to Kubernetes 1.34 and 1.35. It's set explicitly
rather than detected, so the capstone (Post 11) can rerun the same pin after the upgrade to 1.36 and
the scores stay comparable.

| File | What it does |
|---|---|
| `on-node.sh` | On every node: checks `kubeadm`, `kubelet` and `kubectl` against the SHA-512 hashes on dl.k8s.io for the installed version. Read-only |
| `10-namespace.yaml` | The `kube-bench` namespace, labelled `privileged` for Pod Security (the scans read host files and processes) |
| `20-job-control-plane.yaml` | kube-bench on the control plane: `master,etcd,controlplane,node` (sections 1-4) |
| `30-job-worker.yaml` | kube-bench on a worker: `node` (section 4) |
| `apply.sh` / `verify.sh` | Start the Jobs / wait for both and check each printed a summary. FAILs don't fail `verify.sh`, since a baseline is expected to have them |

Section 5 (`policies`) reads cluster objects through the API, so the Jobs leave it out and need no
service account token. Run it with the kube-bench binary on the control plane instead, from the
unpacked v0.17.0 release (download and checksum steps in the post):

```bash
sudo KUBECONFIG=/etc/kubernetes/admin.conf ./kube-bench run --targets policies --benchmark cis-2.0 --config-dir ./cfg
```

## Run

```bash
sudo ./on-node.sh            # on every node (it only reads)
./apply.sh && ./verify.sh    # from here, wherever kubectl works
```

## Read and keep the results

Save them outside the repo clone, so raw output is never committed by accident:

```bash
mkdir -p ~/kb-out
kubectl -n kube-bench logs job/kube-bench-control-plane > ~/kb-out/control-plane.txt
kubectl -n kube-bench logs job/kube-bench-worker > ~/kb-out/worker.txt
grep '^\[FAIL\]' ~/kb-out/control-plane.txt ~/kb-out/worker.txt
```

Sanitize before committing anything to `evidence/02-kube-bench-baseline/`.

## Scan again

A Job runs once and its pod template can't change. To rerun the scans:

```bash
kubectl -n kube-bench delete jobs -l hardening-lab/post=02 && ./apply.sh && ./verify.sh
```

## Undo

```bash
kubectl delete namespace kube-bench
```
