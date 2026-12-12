#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

kubectl apply -f politica.yaml
helm repo add opencost https://opencost.github.io/opencost-helm-chart
helm upgrade --install lab18 opencost/opencost -n opencost --create-namespace \
  --set opencost.prometheus.internal.enabled=false \
  --set opencost.prometheus.external.enabled=true \
  --set opencost.prometheus.external.url=http://prometheus-stack-kube-prom-prometheus.monitoring.svc:9090
kubectl -n opencost port-forward svc/lab18-opencost 19003:9003
