#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.."
scripts/cluster.sh check
export KUBECONFIG="$PWD/.lab-kind/kubeconfig"
case "${1:-}" in
  errores|latencia|normal) exec scripts/carga.sh "$1" ;;
  bloquear-tempo) kubectl apply -f laboratorios/16-gameday/bloqueo.yaml ;;
  recuperar-tempo) kubectl delete -f laboratorios/16-gameday/bloqueo.yaml --ignore-not-found ;;
  *) echo "Uso: $0 {errores|latencia|normal|bloquear-tempo|recuperar-tempo}" >&2; exit 2 ;;
esac
