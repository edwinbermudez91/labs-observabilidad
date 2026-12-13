#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

kubectl apply -f politica.yaml
helm upgrade --install lab18 opencost --repo https://opencost.github.io/opencost-helm-chart \
  --version 2.5.36 -n opencost --create-namespace --wait --timeout 5m \
  --set opencost.metrics.serviceMonitor.enabled=true \
  --set opencost.mcp.enabled=false \
  --set opencost.customPricing.enabled=true \
  --set opencost.customPricing.costModel.CPU=0.04 \
  --set opencost.customPricing.costModel.RAM=0.005 \
  --set opencost.prometheus.internal.enabled=false \
  --set opencost.prometheus.external.enabled=true \
  --set opencost.prometheus.external.url=http://prometheus-stack-kube-prom-prometheus.monitoring.svc:9090
kubectl -n opencost port-forward svc/lab18-opencost 19003:9003
