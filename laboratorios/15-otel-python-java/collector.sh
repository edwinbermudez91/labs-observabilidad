#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

kubectl -n monitoring port-forward svc/otel-collector 14318:4318
