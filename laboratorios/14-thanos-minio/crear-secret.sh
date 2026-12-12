#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

: "${1:?Indica la ruta absoluta de objstore.yml}"
kubectl -n monitoring create secret generic lab14-objstore --from-file="objstore.yml=$1" \
  --dry-run=client -o yaml | kubectl apply -f -
