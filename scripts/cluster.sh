#!/usr/bin/env bash
# Entorno desechable exclusivo del repositorio. No utiliza el contexto del usuario.
set -euo pipefail
umask 077
state="$PWD/.lab-kind"
export KUBECONFIG="$state/kubeconfig"
name=labs-observabilidad
case "${1:-}" in
  create)
    mkdir "$state" || { echo "Ya existe $state. Revisa el entorno antes de continuar." >&2; exit 1; }
    kind create cluster --name "$name" --image kindest/node:v1.34.0 \
      --config tests/kind/cluster.yaml --kubeconfig "$KUBECONFIG"
    kubectl get namespace kube-system -o jsonpath='{.metadata.uid}' > "$state/uid"
    ;;
  check|delete)
    [[ -s "$state/uid" && "$(kubectl config current-context)" == "kind-$name" ]]
    [[ "$(kubectl get namespace kube-system -o jsonpath='{.metadata.uid}')" == "$(cat "$state/uid")" ]]
    if [[ "$1" == delete ]]; then
      kind delete cluster --name "$name" --kubeconfig "$KUBECONFIG"
      rm -f "$state/kubeconfig" "$state/uid"
      rmdir "$state"
    fi
    ;;
  *) exit 2 ;;
esac
