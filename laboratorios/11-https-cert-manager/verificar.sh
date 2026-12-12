#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

curl --fail --cacert lab11.crt --resolve grafana.labs.iximiuz:8443:127.0.0.1 https://grafana.labs.iximiuz:8443/api/health
