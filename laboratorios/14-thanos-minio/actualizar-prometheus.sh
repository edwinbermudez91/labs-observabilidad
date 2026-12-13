#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ -z "${KUBECONFIG:-}" && -s "$PWD/../../.lab-kind/kubeconfig" ]]; then
  export KUBECONFIG="$PWD/../../.lab-kind/kubeconfig"
fi
helm upgrade prometheus-stack kube-prometheus-stack --repo https://prometheus-community.github.io/helm-charts \
  --version 94.2.0 -n monitoring --reuse-values -f values.yaml --wait --timeout 10m
