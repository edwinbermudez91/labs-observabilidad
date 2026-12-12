#!/usr/bin/env bash
set -euo pipefail

case "${1:-}" in
  normal)   total=60;  cada=0 ;;
  errores)  total=120; cada=1 ;;
  latencia) total=160; cada=0 ;;
  slo)      total=420; cada=20 ;;
  *) echo "Uso: $0 {normal|errores|latencia|slo}" >&2; exit 2 ;;
esac

# El contenedor de pagos-api ya cumple el perfil restricted de demo-app.
kubectl exec -i -n demo-app deploy/pagos-api -- python3 - "$1" "$total" "$cada" <<'PY'
import sys
import time
import urllib.error
import urllib.request

modo, total, cada = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
for i in range(1, total + 1):
    fallo = cada > 0 and i % cada == 0
    query = "slow_ms=800" if modo == "latencia" else f"fail={fallo}"
    try:
        with urllib.request.urlopen("http://pagos-api:8080/orders?" + query, timeout=5) as respuesta:
            codigo = respuesta.status
    except urllib.error.HTTPError as error:
        codigo = error.code
    print(f"{i}/{total} HTTP {codigo}", flush=True)
    if codigo != (500 if fallo else 200):
        sys.exit("Respuesta inesperada de pagos-api")
    time.sleep(1 if modo == "errores" else 0.5)
PY
