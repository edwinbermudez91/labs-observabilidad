#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"
if [[ -z "${KUBECONFIG:-}" && -s "$PWD/../../.lab-kind/kubeconfig" ]]; then
  export KUBECONFIG="$PWD/../../.lab-kind/kubeconfig"
fi

: "${LAB14_DISCOVERY:=prometheus-stack-kube-prom-thanos-discovery}"
kubectl apply -f red.yaml
kubectl apply -f - <<YAML
apiVersion: v1
kind: Service
metadata: {name: lab14-store, namespace: monitoring}
spec:
  selector: {app: lab14-store}
  ports:
    - {name: grpc, port: 10901}
---
apiVersion: apps/v1
kind: Deployment
metadata: {name: lab14-store, namespace: monitoring}
spec:
  selector:
    matchLabels: {app: lab14-store}
  template:
    metadata:
      labels: {app: lab14-store}
    spec:
      containers:
        - name: store
          image: quay.io/thanos/thanos:v0.39.2
          args: [store, --objstore.config-file=/etc/thanos/objstore.yml, --data-dir=/var/thanos, --sync-block-duration=15s]
          volumeMounts:
            - {name: config, mountPath: /etc/thanos, readOnly: true}
            - {name: index, mountPath: /var/thanos}
      volumes:
        - name: config
          secret: {secretName: lab14-objstore}
        - name: index
          emptyDir: {}
YAML
kubectl -n monitoring run lab14-query --image=quay.io/thanos/thanos:v0.39.2 --restart=Never -- \
  query --query.replica-label=prometheus_replica \
  "--endpoint=dnssrv+_grpc._tcp.${LAB14_DISCOVERY}.monitoring.svc.cluster.local" \
  --endpoint=lab14-store.monitoring.svc.cluster.local:10901
kubectl -n monitoring wait pod/lab14-query --for=condition=Ready --timeout=180s
kubectl -n monitoring port-forward pod/lab14-query 19090:10902
