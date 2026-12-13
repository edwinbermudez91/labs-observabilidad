#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ -z "${KUBECONFIG:-}" && -s "$PWD/../../.lab-kind/kubeconfig" ]]; then
  export KUBECONFIG="$PWD/../../.lab-kind/kubeconfig"
fi

if ! kubectl -n monitoring get secret lab14-minio >/dev/null 2>&1; then
  usuario=$(openssl rand -hex 12)
  clave=$(openssl rand -hex 24)
  printf 'MINIO_ROOT_USER=%s\nMINIO_ROOT_PASSWORD=%s\n' "$usuario" "$clave" |
    kubectl -n monitoring create secret generic lab14-minio --from-env-file=/dev/stdin
fi
usuario=$(kubectl -n monitoring get secret lab14-minio -o 'go-template={{index .data "MINIO_ROOT_USER" | base64decode}}')
clave=$(kubectl -n monitoring get secret lab14-minio -o 'go-template={{index .data "MINIO_ROOT_PASSWORD" | base64decode}}')
printf 'type: S3\nconfig:\n  bucket: thanos\n  endpoint: lab14-minio.monitoring.svc:9000\n  access_key: "%s"\n  secret_key: "%s"\n  insecure: true\n' "$usuario" "$clave" |
  kubectl -n monitoring create secret generic lab14-objstore --from-file=objstore.yml=/dev/stdin \
    --dry-run=client -o yaml | kubectl apply -f -

kubectl apply -f minio.yaml
kubectl -n monitoring rollout status deployment/lab14-minio --timeout=180s
# Las variables se expanden dentro del contenedor MinIO.
# shellcheck disable=SC2016
kubectl -n monitoring exec deployment/lab14-minio -- sh -ec '
  mc alias set lab14 http://127.0.0.1:9000 "$MINIO_ROOT_USER" "$MINIO_ROOT_PASSWORD"
  mc mb --ignore-existing lab14/thanos
'
