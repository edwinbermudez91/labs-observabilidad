#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

: "${LAB13_REPO:?Indica la URL de tu repositorio Git}"
: "${LAB13_REF:?Indica la rama de práctica}"
kubectl apply -f - <<YAML
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: lab13-pagos
  namespace: argocd
spec:
  project: default
  source:
    repoURL: $LAB13_REPO
    targetRevision: $LAB13_REF
    path: manifiestos/lab-06-red-metrics
  destination:
    server: https://kubernetes.default.svc
    namespace: demo-app
  syncPolicy:
    automated:
      selfHeal: true
YAML
kubectl -n argocd get application lab13-pagos -o jsonpath='{.status.sync.status} {.status.health.status}'
