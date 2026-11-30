#!/usr/bin/env bash
set -euo pipefail
# Post 2, on every node: check kubeadm, kubelet and kubectl against the SHA-512 hashes the
# Kubernetes project publishes for the installed version. Changes nothing; exits non-zero on a
# mismatch. A match proves the files equal the upstream release, not that the release is clean

version=$(kubelet --version | awk '{ print $2 }') # e.g. v1.35.9
case "$(uname -m)" in
  x86_64) arch=amd64 ;;
  aarch64) arch=arm64 ;;
  *) echo "Unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

echo "$(hostname): Kubernetes $version binaries against dl.k8s.io"
for b in kubeadm kubelet kubectl; do
  path=$(command -v "$b") || { echo "$b isn't installed" >&2; exit 1; }
  curl -fsSL --retry 3 -o "$tmp/$b.sha512" "https://dl.k8s.io/release/$version/bin/linux/$arch/$b.sha512"
  echo "$(cat "$tmp/$b.sha512")  $path" | sha512sum -c -
done
