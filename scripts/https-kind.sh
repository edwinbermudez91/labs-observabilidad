#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.."
scripts/cluster.sh check
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"

helm upgrade --install cert-manager cert-manager \
  --repo https://charts.jetstack.io --version v1.21.3 \
  --namespace cert-manager --create-namespace --set crds.enabled=true \
  --wait --timeout 5m
laboratorios/11-https-cert-manager/instalar.sh
laboratorios/11-https-cert-manager/verificar.sh
