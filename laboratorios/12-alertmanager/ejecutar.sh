#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

docker network create lab12
docker run -d --name lab12-receptor --network lab12 --network-alias receptor \
  -v "$PWD/receptor.py:/app.py:ro" python:3.12.10-alpine3.21 python /app.py
docker run -d --name lab12-am --network lab12 -p 127.0.0.1:19093:9093 \
  -v "$PWD/alertmanager.yml:/etc/alertmanager/alertmanager.yml:ro" prom/alertmanager:v0.28.1
for intento in {1..30}; do
  if curl -fsS http://127.0.0.1:19093/-/ready >/dev/null 2>&1; then break; fi
  if [[ "$intento" == 30 ]]; then docker logs lab12-am >&2; exit 1; fi
  sleep 1
done
curl --silent --show-error --fail -H 'Content-Type: application/json' -d '[
  {"labels":{"alertname":"PagosApiHighErrorRate","severity":"critical","service":"pagos-api"}},
  {"labels":{"alertname":"PruebaWarning","severity":"warning","service":"pagos-api"}}
]' http://127.0.0.1:19093/api/v2/alerts
for intento in {1..30}; do
  registro=$(docker logs lab12-receptor)
  if [[ "$registro" == *PagosApiHighErrorRate* ]]; then
    [[ "$registro" != *PruebaWarning* ]]
    printf '%s\n' "$registro"
    exit 0
  fi
  sleep 1
done
echo "No llegó la alerta crítica al receptor" >&2
exit 1
