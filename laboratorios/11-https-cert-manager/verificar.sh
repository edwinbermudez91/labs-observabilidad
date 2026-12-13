#!/usr/bin/env bash
set -euo pipefail
cd -- "$(dirname -- "${BASH_SOURCE[0]}")"

# El Service de Gateway de Cilium no selecciona pods para port-forward.
# La petición sale de demo-app y conserva el nombre DNS TLS de Grafana.
kubectl exec -i -n demo-app deploy/pagos-api -- python3 -c '
import http.client
import json
import socket
import ssl
import sys
import time

hostname = "grafana.labs.iximiuz"
gateway = "cilium-gateway-monitoring-gateway.monitoring.svc"
context = ssl.create_default_context(cadata=sys.stdin.read())

class GatewayConnection(http.client.HTTPSConnection):
    def connect(self):
        raw_socket = socket.create_connection((gateway, 443), timeout=self.timeout)
        try:
            self.sock = self._context.wrap_socket(raw_socket, server_hostname=hostname)
        except BaseException:
            raw_socket.close()
            raise

for attempt in range(24):
    connection = GatewayConnection(hostname, timeout=4, context=context)
    try:
        connection.request("GET", "/api/health")
        response = connection.getresponse()
        if response.status == 200 and json.load(response).get("database") == "ok":
            print("Grafana HTTPS OK. CA, nombre TLS y salud de la base de datos verificados.")
            break
        error = f"HTTP {response.status}"
    except (OSError, http.client.HTTPException, ValueError) as exc:
        error = str(exc)
    finally:
        connection.close()
    if attempt == 23:
        sys.exit(f"Grafana HTTPS: {error}")
    time.sleep(3)
' < lab11.crt
