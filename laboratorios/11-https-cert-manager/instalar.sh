#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

listeners=$(kubectl -n monitoring get gateway monitoring-gateway -o jsonpath='{.spec.listeners[*].name}')
umask 077
ca_secret=$(kubectl -n monitoring get secret lab11-ca --ignore-not-found -o name)
if [[ -z "$ca_secret" ]]; then
  ca_dir=$(mktemp -d)
  trap 'rm -f "$ca_dir/ca.key" "$ca_dir/ca.crt"; rmdir "$ca_dir"' EXIT
  openssl req -x509 -newkey rsa:3072 -nodes -days 7 -subj /CN=Observabilidad-Lab \
    -addext basicConstraints=critical,CA:TRUE -addext keyUsage=critical,keyCertSign \
    -keyout "$ca_dir/ca.key" -out "$ca_dir/ca.crt"
  kubectl -n monitoring create secret tls lab11-ca --key="$ca_dir/ca.key" --cert="$ca_dir/ca.crt"
fi
kubectl -n monitoring get secret lab11-ca -o 'go-template={{index .data "tls.crt" | base64decode}}' > lab11.crt
kubectl apply -f - <<'YAML'
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: {name: lab11, namespace: monitoring}
spec:
  ca:
    secretName: lab11-ca
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: {name: lab11, namespace: monitoring}
spec:
  secretName: lab11-grafana-tls
  duration: 144h
  renewBefore: 24h
  dnsNames: [grafana.labs.iximiuz]
  issuerRef: {name: lab11, kind: Issuer}
YAML
kubectl -n monitoring wait certificate/lab11 --for=condition=Ready --timeout=120s
if [[ " $listeners " != *' lab11-https '* ]]; then
  kubectl -n monitoring patch gateway monitoring-gateway --type=json -p='[
  {"op":"add","path":"/spec/listeners/-","value":{"name":"lab11-https","hostname":"grafana.labs.iximiuz","port":443,"protocol":"HTTPS","tls":{"mode":"Terminate","certificateRefs":[{"name":"lab11-grafana-tls"}]},"allowedRoutes":{"namespaces":{"from":"Same"}}}}
]'
fi
