#!/usr/bin/env bash
set -euo pipefail
mode=${1:-render}
if [[ "$mode" == install ]]; then
  export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
  scripts/cluster.sh check
  kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.1/standard-install.yaml
  kubectl apply -f manifiestos/prometheus-operator/namespace.yaml
elif [[ "$mode" != render ]]; then
  exit 2
fi

chart() {
  local release=$1 package=$2 version=$3 repo=$4 namespace=$5
  shift 5
  local args=("$release" "$package" --version "$version" --repo "$repo" -n "$namespace" "$@")
  echo "$release $version"
  if [[ "$mode" == render ]]; then
    helm template "${args[@]}" --kube-version 1.34.0 >/dev/null
  else
    helm upgrade --install "${args[@]}" --wait --timeout 10m
  fi
}

cilium=https://helm.cilium.io
grafana=https://grafana.github.io/helm-charts
network=(cilium cilium 1.20.5 "$cilium" kube-system
  --set operator.replicas=1 --set ipam.mode=kubernetes --set kubeProxyReplacement=true
  --set k8sServiceHost=labs-observabilidad-control-plane --set k8sServicePort=6443
  --set gatewayAPI.enabled=true)
# Instalar los CRD de Prometheus antes de activar los ServiceMonitor de Hubble.
if [[ "$mode" == install ]]; then
  chart "${network[@]}"
  kubectl wait node --all --for=condition=Ready --timeout=180s
  kubectl apply -f tests/kind/pool.yaml
fi
chart prometheus-stack kube-prometheus-stack 94.2.0 https://prometheus-community.github.io/helm-charts monitoring \
  -f manifiestos/prometheus-operator/values.yaml -f tests/kind/storage.yaml
chart "${network[@]}" -f manifiestos/lab-09-ebpf-hubble-tetragon/01-cilium-hubble-values.yaml
chart loki loki 7.7.0 "$grafana" monitoring -f manifiestos/lab-07-loki-alloy/01-loki-values.yaml
chart alloy alloy 1.16.1 "$grafana" monitoring -f manifiestos/lab-07-loki-alloy/02-alloy-values.yaml
chart tempo tempo 3.2.2 https://grafana-community.github.io/helm-charts monitoring -f manifiestos/lab-08-otel-tempo/01-tempo-values.yaml
chart tetragon tetragon 1.8.0 "$cilium" kube-system -f manifiestos/lab-09-ebpf-hubble-tetragon/04-tetragon-values.yaml

if [[ "$mode" == install ]]; then
  kubectl apply -f manifiestos/seguridad/ -f manifiestos/gateway-api/
  kubectl apply -f manifiestos/lab-06-red-metrics/ -f manifiestos/lab-10-sre-slos/
  kubectl apply -f manifiestos/lab-07-loki-alloy/03-grafana-loki-datasource.yaml \
    -f manifiestos/lab-08-otel-tempo/02-otel-collector.yaml \
    -f manifiestos/lab-08-otel-tempo/03-grafana-tempo-datasource.yaml \
    -f manifiestos/lab-09-ebpf-hubble-tetragon/02-hubble-ui-route.yaml \
    -f manifiestos/lab-09-ebpf-hubble-tetragon/03-tetragon-policy.yaml
  kubectl rollout status deploy/pagos-api -n demo-app --timeout=180s
  kubectl rollout status deploy/otel-collector -n monitoring --timeout=180s
  kubectl wait -n monitoring gateway/monitoring-gateway --for=condition=Programmed --timeout=180s
fi
